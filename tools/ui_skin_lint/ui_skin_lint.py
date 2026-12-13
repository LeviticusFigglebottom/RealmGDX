#!/usr/bin/env python3
"""UI skin linter for RealmGDX (OFFLOAD JOB-036, docs/UI_STYLE.md, docs/UI_SCREENS.md).

Validates every UI skin JSON under `data/themes/fantasy/ui/` against:
  - 1-to-1 coverage of all cultures in `data/cultures/` (excluding `_*`), plus `neutral` and `dark`
  - Required schema & types compatible with Godot `UiSkin`
  - Canonical palette membership against `game/world/voxel_palette.gd` and `data/cultures/_shared.json`
    (`requested_palette.groups`), with exact hex matching
  - Exact WCAG 2.1 sRGB relative luminance contrast ratios (`ink` and `ink_muted` on `ground` >= 4.5:1;
    also checked on `rot_ground` when present; `accent` >= 3.0:1, warning if < 4.5:1)
  - Register assignments matching `docs/UI_STYLE.md` §1.1 (`whimsical` | `regal` | `dark`)
  - Anti-cartoony & legibility rules (`radius` in 0..4, `margin_px >= 26`, upright text, no dropped comic fonts)
  - Special skin contracts (`goblin_warren` scavenged mismatched frames with upright text; `fjordfolk` rune font)

Read-only (writes only to optional `--out` / `--json` paths). Python 3.11+ standard library only.
Exit codes:
  0 = completed (and, with `--strict`, 0 errors)
  1 = `--strict` and at least one error
  2 = input directory/file could not be loaded (missing dir/file or unreadable/unparseable required inputs)
"""
from __future__ import annotations

import argparse
import glob
import json
import os
import re
import sys

TOOL_VERSION = "1.0"

SPECIAL_SKINS = ("neutral", "dark")
VALID_REGISTERS = ("whimsical", "regal", "dark")
VALID_MATERIALS = ("vellum", "leather", "plank", "slate", "plaster", "weave", "stone", "ledger")
VALID_GRAINS = ("grain", "fibre", "mottle", "stone", "chalk")
VALID_FRAMES = ("double_rule", "knotwork", "meander", "stitched", "stepped", "scavenged")
NON_SCAVENGED_FRAMES = tuple(f for f in VALID_FRAMES if f != "scavenged")
SCAVENGED_CORNERS = ("top_left", "top_right", "bottom_left", "bottom_right")

# Binding register defaults from docs/UI_STYLE.md §1.1 (owner decision 2026-12-13).
EXPECTED_REGISTERS: dict[str, str] = {
    "hearthfolk": "whimsical",
    "hedgefolk": "whimsical",
    "canopy_kin": "whimsical",
    "clanfolk": "whimsical",
    "steppe_riders": "whimsical",
    "imperial": "regal",
    "wellfolk": "regal",
    "fjordfolk": "regal",
    "neutral": "regal",
    "goblin_warren": "dark",
    "forgefolk": "dark",
    "fenfolk": "dark",
    "dark": "dark",
}

# Dropped cartoonish fonts (docs/UI_STYLE.md §4) plus comic/novelty guardrails.
DROPPED_FONTS = (
    "creepster",
    "hennypenny",
    "cinzeldecorative",
    "comicsans",
    "papyrus",
)

# Universal writing grounds / ink / hardware groups allowed on any culture skin without triggering W02.
UNIVERSAL_UI_GROUPS = frozenset({
    "linen", "paper", "plast", "whitewash", "canvas", "chalk", "bone", "white",
    "black", "dark", "char", "brass", "gold", "iron", "copper", "leather",
})

HEX_RE = re.compile(r"^#[0-9a-fA-F]{6}$")
FONT_PATH_RE = re.compile(r"^res://fonts/[A-Za-z0-9._-]+\.(?:ttf|otf)$")
VP_ADD_RE = re.compile(r'_add\(&"([a-z0-9_]+)",\s*\[([^\]]+)\]')
VP_HEX_RE = re.compile(r"#[0-9a-fA-F]{6}")

MIN_BODY_CONTRAST = 4.5
MIN_ACCENT_ERROR_CONTRAST = 3.0
MIN_MARGIN_PX = 26
MAX_RADIUS_PX = 4


class InputError(Exception):
    pass


class _DupDict(dict):
    duplicate_keys: list[str]


def _dup_pairs_hook(pairs: list[tuple[str, object]]) -> dict:
    seen: dict = {}
    dups: list[str] = []
    for k, v in pairs:
        if k in seen:
            dups.append(k)
        seen[k] = v
    if dups:
        d = _DupDict(seen)
        d.duplicate_keys = dups
        return d
    return seen


def _collect_dup_keys(obj: object, path: str = "$") -> list[tuple[str, str]]:
    out: list[tuple[str, str]] = []
    if isinstance(obj, _DupDict):
        for k in obj.duplicate_keys:
            out.append((path, k))
    if isinstance(obj, dict):
        for k, v in obj.items():
            out.extend(_collect_dup_keys(v, f"{path}.{k}"))
    elif isinstance(obj, list):
        for i, v in enumerate(obj):
            out.extend(_collect_dup_keys(v, f"{path}[{i}]"))
    return out


# ----------------------------------------------------------------------------------------------- WCAG 2.1 math
def relative_luminance(hex_color: str) -> float:
    """Exact WCAG 2.1 sRGB relative luminance for a `#RRGGBB` string."""
    if not isinstance(hex_color, str) or not HEX_RE.match(hex_color):
        raise ValueError(f"invalid hex color: {hex_color!r}")
    r = int(hex_color[1:3], 16) / 255.0
    g = int(hex_color[3:5], 16) / 255.0
    b = int(hex_color[5:7], 16) / 255.0

    def _lin(c: float) -> float:
        return c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4

    return 0.2126 * _lin(r) + 0.7152 * _lin(g) + 0.0722 * _lin(b)


def contrast_ratio(hex_a: str, hex_b: str) -> float:
    """Exact WCAG 2.1 contrast ratio in [1.0, 21.0]."""
    la = relative_luminance(hex_a)
    lb = relative_luminance(hex_b)
    hi, lo = (la, lb) if la >= lb else (lb, la)
    return (hi + 0.05) / (lo + 0.05)


# ----------------------------------------------------------------------------------------------- loaders
def load_voxel_palette(path: str) -> dict[str, list[str]]:
    """Parses `_add(&"group", ["#rrggbb", ...])` definitions from `game/world/voxel_palette.gd`."""
    try:
        with open(path, encoding="utf-8") as fh:
            text = fh.read()
    except OSError as exc:
        raise InputError(f"cannot read voxel palette '{path}': {exc}") from exc
    groups: dict[str, list[str]] = {}
    for m in VP_ADD_RE.finditer(text):
        name = m.group(1)
        hexes = [h.lower() for h in VP_HEX_RE.findall(m.group(2))]
        lst = groups.setdefault(name, [])
        for h in hexes:
            if h not in lst:
                lst.append(h)
    return groups


def resolve_default_palette_path(cultures_dir: str, skins_dir: str) -> str | None:
    """Finds `game/world/voxel_palette.gd` relative to the given directories or CWD."""
    candidates = [
        os.path.join(os.path.abspath(cultures_dir), "..", "..", "game", "world", "voxel_palette.gd"),
        os.path.join(os.path.abspath(skins_dir), "..", "..", "..", "..", "game", "world", "voxel_palette.gd"),
        os.path.join(os.getcwd(), "game", "world", "voxel_palette.gd"),
        os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "game", "world", "voxel_palette.gd"),
    ]
    for p in candidates:
        norm = os.path.normpath(p)
        if os.path.isfile(norm):
            try:
                rel = os.path.relpath(norm)
                if not rel.startswith(".."):
                    return rel.replace(os.sep, "/")
            except ValueError:
                pass
            return norm
    return None


def _collect_strings(obj: object) -> set[str]:
    out: set[str] = set()
    if isinstance(obj, str):
        out.add(obj)
    elif isinstance(obj, list):
        for item in obj:
            out.update(_collect_strings(item))
    elif isinstance(obj, dict):
        for k, v in obj.items():
            if isinstance(k, str):
                out.add(k)
            out.update(_collect_strings(v))
    return out


def load_cultures_and_requested_palette(
    cultures_dir: str,
) -> tuple[dict[str, dict], dict[str, list[str]]]:
    """Loads all non-underscore culture JSONs plus `_shared.json -> requested_palette.groups`."""
    if not os.path.isdir(cultures_dir):
        raise InputError(f"cultures directory not found: {cultures_dir}")
    cultures: dict[str, dict] = {}
    for path in sorted(glob.glob(os.path.join(cultures_dir, "*.json"))):
        base = os.path.basename(path)
        if base.startswith("_"):
            continue
        stem = base[:-5]
        try:
            with open(path, encoding="utf-8") as fh:
                doc = json.load(fh)
        except (OSError, UnicodeDecodeError, json.JSONDecodeError) as exc:
            raise InputError(f"cannot load culture '{path}': {exc}") from exc
        if not isinstance(doc, dict):
            raise InputError(f"culture file '{path}' is not a JSON object")
        cid = doc.get("id", stem)
        if not isinstance(cid, str) or not cid:
            raise InputError(f"culture file '{path}' has invalid id")
        cultures[cid] = doc

    req_groups: dict[str, list[str]] = {}
    shared_path = os.path.join(cultures_dir, "_shared.json")
    if os.path.isfile(shared_path):
        try:
            with open(shared_path, encoding="utf-8") as fh:
                shared = json.load(fh)
        except (OSError, UnicodeDecodeError, json.JSONDecodeError) as exc:
            raise InputError(f"cannot load '{shared_path}': {exc}") from exc
        groups = ((shared.get("requested_palette") or {}).get("groups") or {}) if isinstance(shared, dict) else {}
        if isinstance(groups, dict):
            for gname, gval in groups.items():
                if isinstance(gval, dict) and isinstance(gval.get("hex"), list):
                    req_groups[gname] = [
                        h.lower() for h in gval["hex"] if isinstance(h, str) and HEX_RE.match(h)
                    ]
    return cultures, req_groups


def load_skins_dir(skins_dir: str) -> list[tuple[str, str, dict | None, str | None, list[tuple[str, str]]]]:
    """Reads all non-underscore `*.json` files in `skins_dir`.

    Returns list of `(stem, path, parsed_dict_or_None, parse_error_or_None, dup_keys)`.
    """
    if not os.path.isdir(skins_dir):
        raise InputError(f"skins directory not found: {skins_dir}")
    rows = []
    for path in sorted(glob.glob(os.path.join(skins_dir, "*.json"))):
        base = os.path.basename(path)
        if base.startswith("_"):
            continue
        stem = base[:-5]
        try:
            with open(path, "rb") as fh:
                raw = fh.read()
            if raw.startswith(b"\xef\xbb\xbf"):
                rows.append((stem, path, None, "UTF-8 BOM at start of file", []))
                continue
            text = raw.decode("utf-8")
            doc = json.loads(text, object_pairs_hook=_dup_pairs_hook)
        except UnicodeDecodeError as exc:
            rows.append((stem, path, None, f"invalid UTF-8: {exc}", []))
            continue
        except json.JSONDecodeError as exc:
            rows.append((stem, path, None, f"JSON parse error line {exc.lineno} col {exc.colno}: {exc.msg}", []))
            continue
        dups = _collect_dup_keys(doc)
        if not isinstance(doc, dict):
            rows.append((stem, path, None, "root JSON value must be an object", dups))
            continue
        rows.append((stem, path, doc, None, dups))
    return rows


# ----------------------------------------------------------------------------------------------- linter
class Report:
    def __init__(self) -> None:
        self.errors: list[tuple[str, str, str]] = []
        self.warnings: list[tuple[str, str, str]] = []
        self.info: list[tuple[str, str, str]] = []
        self.summary_rows: list[dict] = []

    def err(self, code: str, skin: str, msg: str) -> None:
        self.errors.append((code, skin, msg))

    def warn(self, code: str, skin: str, msg: str) -> None:
        self.warnings.append((code, skin, msg))

    def note(self, code: str, skin: str, msg: str) -> None:
        self.info.append((code, skin, msg))


def _normalize_font_name(font_path: str) -> str:
    base = os.path.basename(font_path)
    stem = os.path.splitext(base)[0]
    return re.sub(r"[^a-z0-9]", "", stem.lower())


def _check_font_field(rep: Report, skin_id: str, field: str, val: object, required: bool = True) -> None:
    if val is None:
        if required:
            rep.err("E03", skin_id, f"missing required font field '{field}'")
        return
    if not isinstance(val, str) or not val.strip():
        rep.err("E03", skin_id, f"font field '{field}' must be a non-empty string")
        return
    if not FONT_PATH_RE.match(val):
        rep.err("E03", skin_id, f"font field '{field}'='{val}' must match 'res://fonts/<Name>.ttf|otf'")
    norm = _normalize_font_name(val)
    for banned in DROPPED_FONTS:
        if banned in norm:
            rep.err("E07", skin_id, f"font field '{field}' uses dropped/cartoonish font '{val}' (matches '{banned}')")
            return
    if field == "body_font" and "ebgaramond" not in norm:
        rep.err("E03", skin_id, f"body_font '{val}' must be EB Garamond (docs/UI_STYLE.md §4)")
    if field == "label_font" and ("cinzel" not in norm or "decorative" in norm):
        rep.err("E03", skin_id, f"label_font '{val}' must be Cinzel (not Cinzel Decorative, docs/UI_STYLE.md §4)")


def _extract_color_slot(
    rep: Report,
    skin_id: str,
    slot_name: str,
    val: object,
    palette: dict[str, list[str]],
    required: bool = True,
) -> tuple[str | None, str | None]:
    """Validates a color slot `{group, hex, [shade_index]}` against `palette`. Returns `(group, hex)`."""
    if val is None:
        if required:
            rep.err("E03", skin_id, f"missing required color field '{slot_name}'")
        return None, None
    if not isinstance(val, dict):
        rep.err("E03", skin_id, f"color field '{slot_name}' must be an object with 'group' and 'hex'")
        return None, None
    group = val.get("group")
    hx = val.get("hex")
    if not isinstance(group, str) or not group.strip():
        rep.err("E03", skin_id, f"'{slot_name}.group' must be a non-empty string")
        group = None
    if not isinstance(hx, str) or not HEX_RE.match(hx):
        rep.err("E03", skin_id, f"'{slot_name}.hex'='{hx!r}' must be a '#RRGGBB' hex color")
        hx = None
    else:
        hx = hx.lower()

    if group is not None and palette:
        if group not in palette:
            rep.err(
                "E04",
                skin_id,
                f"'{slot_name}.group'='{group}' is not in voxel_palette.gd or cultures/_shared.json requested_palette",
            )
        elif hx is not None:
            valid_hexes = palette[group]
            if hx not in valid_hexes:
                rep.err(
                    "E04",
                    skin_id,
                    f"'{slot_name}.hex'='{hx}' does not belong to palette group '{group}' (has {valid_hexes})",
                )
            if "shade_index" in val:
                si = val["shade_index"]
                if not isinstance(si, int) or isinstance(si, bool) or si < 0 or si >= len(valid_hexes):
                    rep.err(
                        "E04",
                        skin_id,
                        f"'{slot_name}.shade_index'={si!r} is out of range for group '{group}' (len {len(valid_hexes)})",
                    )
                elif valid_hexes[si] != hx:
                    rep.err(
                        "E04",
                        skin_id,
                        f"'{slot_name}.hex'='{hx}' does not match {group}[{si}]='{valid_hexes[si]}'",
                    )
    return group, hx


def check_skins(
    skin_rows: list[tuple[str, str, dict | None, str | None, list[tuple[str, str]]]],
    cultures: dict[str, dict],
    palette: dict[str, list[str]],
) -> Report:
    rep = Report()
    expected_ids = set(cultures.keys()) | set(SPECIAL_SKINS)
    seen_stems: dict[str, dict | None] = {}
    seen_doc_ids: dict[str, str] = {}

    for stem, path, doc, parse_err, dup_keys in skin_rows:
        seen_stems[stem] = doc
        if parse_err is not None:
            rep.err("E03", stem, f"{os.path.basename(path)}: {parse_err}")
            continue
        for jpath, dkey in dup_keys:
            rep.err("E03", stem, f"duplicate JSON key '{dkey}' at {jpath}")
        if stem not in expected_ids:
            rep.err("E02", stem, f"skin '{stem}.json' does not match any culture in data/cultures/ or special skin {SPECIAL_SKINS}")

    # E01 coverage: every culture + neutral + dark must exist
    for cid in sorted(cultures.keys()):
        if cid not in seen_stems:
            rep.err("E01", cid, f"culture '{cid}' has no skin file '{cid}.json'")
    for sp in SPECIAL_SKINS:
        if sp not in seen_stems:
            rep.err("E01", sp, f"required special skin '{sp}.json' is missing")

    # Precompute each culture's referenced palette groups
    culture_own_groups: dict[str, set[str]] = {}
    pal_keys = set(palette.keys())
    for cid, cdoc in cultures.items():
        culture_own_groups[cid] = _collect_strings(cdoc) & pal_keys

    # Validate each parsed skin
    for stem, path, doc, parse_err, _dup_keys in skin_rows:
        if doc is None:
            continue

        # id check
        doc_id = doc.get("id")
        if not isinstance(doc_id, str) or not doc_id:
            rep.err("E03", stem, "missing or invalid required string field 'id'")
        else:
            if doc_id != stem:
                rep.err("E02", stem, f"skin id '{doc_id}' does not match filename stem '{stem}'")
            if doc_id in seen_doc_ids:
                rep.err("E02", stem, f"duplicate skin id '{doc_id}' (already defined in {seen_doc_ids[doc_id]})")
            seen_doc_ids[doc_id] = os.path.basename(path)

        # register check
        reg = doc.get("register")
        if not isinstance(reg, str) or reg not in VALID_REGISTERS:
            rep.err("E06", stem, f"invalid register {reg!r}; must be one of {VALID_REGISTERS}")
        elif stem in EXPECTED_REGISTERS and reg != EXPECTED_REGISTERS[stem]:
            rep.err(
                "E06",
                stem,
                f"register '{reg}' disagrees with docs/UI_STYLE.md §1.1 (expected '{EXPECTED_REGISTERS[stem]}')",
            )

        # scope check (optional, if present must align with special/culture)
        if "scope" in doc:
            sc = doc["scope"]
            expected_sc = stem if stem in SPECIAL_SKINS else "culture"
            if stem in expected_ids and sc != expected_sc:
                rep.err("E03", stem, f"scope '{sc}' disagrees with expected '{expected_sc}'")

        # material check (object preferred so datalint R104 stays at 0 warnings; bare string accepted with W01)
        mat = doc.get("material")
        mat_kind: str | None = None
        if isinstance(mat, dict):
            mk = mat.get("kind")
            if not isinstance(mk, str) or mk not in VALID_MATERIALS:
                rep.err("E03", stem, f"material.kind={mk!r} must be one of {VALID_MATERIALS}")
            else:
                mat_kind = mk
            gr = mat.get("grain")
            if not isinstance(gr, str) or gr not in VALID_GRAINS:
                rep.err("E03", stem, f"material.grain={gr!r} must be one of {VALID_GRAINS}")
            op = mat.get("noise_opacity")
            if not isinstance(op, (int, float)) or isinstance(op, bool) or not (0.0 <= float(op) <= 0.25):
                rep.err("E03", stem, f"material.noise_opacity={op!r} must be a number in [0.0, 0.25]")
        elif isinstance(mat, str):
            if mat not in VALID_MATERIALS:
                rep.err("E03", stem, f"material={mat!r} must be one of {VALID_MATERIALS}")
            else:
                mat_kind = mat
                rep.warn(
                    "W01",
                    stem,
                    "material is a bare string; use object {kind, grain, noise_opacity} so datalint R104 stays clean",
                )
        else:
            rep.err("E03", stem, "missing or invalid required field 'material'")

        # frame_kind check
        fk = doc.get("frame_kind")
        if not isinstance(fk, str) or fk not in VALID_FRAMES:
            rep.err("E03", stem, f"frame_kind={fk!r} must be one of {VALID_FRAMES}")

        # radius (anti-cartoony 0..4)
        rad = doc.get("radius")
        if not isinstance(rad, int) or isinstance(rad, bool):
            rep.err("E03", stem, f"radius={rad!r} must be an integer")
        elif rad < 0 or rad > MAX_RADIUS_PX:
            rep.err(
                "E07",
                stem,
                f"radius={rad} violates anti-cartoony rule (must be in 0..{MAX_RADIUS_PX} px)",
            )

        # margin_px (>= 26 per UI_STYLE.md §3 rule 3)
        mpx = doc.get("margin_px")
        if not isinstance(mpx, int) or isinstance(mpx, bool):
            rep.err("E03", stem, f"margin_px={mpx!r} must be an integer")
        elif mpx < MIN_MARGIN_PX:
            rep.err(
                "E07",
                stem,
                f"margin_px={mpx} violates docs/UI_STYLE.md §3 rule 3 (minimum {MIN_MARGIN_PX} px)",
            )

        # upright_text (UI_STYLE.md §3 rule 1)
        if "upright_text" in doc and doc["upright_text"] is not True:
            rep.err("E07", stem, "upright_text must be true (docs/UI_STYLE.md §3 rule 1: no tilted text)")

        # dark skin gore rule
        if stem == "dark" and doc.get("gore_frame_allowed") is True:
            rep.err("E06", stem, "dark skin must never allow gore in the frame (docs/UI_STYLE.md §1.1 rule 2)")

        # fonts
        _check_font_field(rep, stem, "display_font", doc.get("display_font"), required=True)
        _check_font_field(rep, stem, "body_font", doc.get("body_font"), required=True)
        _check_font_field(rep, stem, "label_font", doc.get("label_font"), required=True)
        for opt_f in ("body_font_italic", "body_font_semibold", "rune_font"):
            if opt_f in doc:
                _check_font_field(rep, stem, opt_f, doc.get(opt_f), required=False)

        if stem == "fjordfolk":
            rf = doc.get("rune_font")
            if not isinstance(rf, str) or "runic" not in _normalize_font_name(rf):
                rep.err("E08", stem, "fjordfolk skin must define 'rune_font' pointing to NotoSansRunic (UI_STYLE.md §4)")

        # scavenged frames check (Goblin binding decision)
        if stem == "goblin_warren" and fk != "scavenged":
            rep.err("E08", stem, "goblin_warren skin must use frame_kind='scavenged' (PR #25 binding decision)")
        if fk == "scavenged" or "scavenged_frames" in doc:
            sf = doc.get("scavenged_frames")
            if not isinstance(sf, dict):
                rep.err("E08", stem, "frame_kind='scavenged' requires a 'scavenged_frames' metadata object")
            else:
                rot = sf.get("text_column_rotation_deg", 0)
                if rot != 0:
                    rep.err("E07", stem, f"scavenged_frames.text_column_rotation_deg={rot} must be 0 (upright text)")
                sources = set()
                for corner in SCAVENGED_CORNERS:
                    entry = sf.get(corner)
                    if not isinstance(entry, dict):
                        rep.err("E08", stem, f"scavenged_frames missing corner '{corner}'")
                        continue
                    src_skin = entry.get("source_skin")
                    cfk = entry.get("frame_kind")
                    if not isinstance(src_skin, str) or src_skin == stem or src_skin not in expected_ids:
                        rep.err(
                            "E08",
                            stem,
                            f"scavenged_frames.{corner}.source_skin={src_skin!r} must reference another valid skin",
                        )
                    else:
                        sources.add(src_skin)
                    if not isinstance(cfk, str) or cfk not in NON_SCAVENGED_FRAMES:
                        rep.err(
                            "E08",
                            stem,
                            f"scavenged_frames.{corner}.frame_kind={cfk!r} must be one of {NON_SCAVENGED_FRAMES}",
                        )
                if len(sources) < 2:
                    rep.err(
                        "E08",
                        stem,
                        "scavenged_frames must reference at least 2 distinct source skins for mismatched salvage",
                    )

        # colors + palette membership
        g_grp, g_hex = _extract_color_slot(rep, stem, "ground", doc.get("ground"), palette, required=True)
        i_grp, i_hex = _extract_color_slot(rep, stem, "ink", doc.get("ink"), palette, required=True)
        m_grp, m_hex = _extract_color_slot(rep, stem, "ink_muted", doc.get("ink_muted"), palette, required=False)
        a_grp, a_hex = _extract_color_slot(rep, stem, "accent", doc.get("accent"), palette, required=True)
        mt_grp, mt_hex = _extract_color_slot(rep, stem, "metal", doc.get("metal"), palette, required=True)
        rg_grp, rg_hex = _extract_color_slot(rep, stem, "rot_ground", doc.get("rot_ground"), palette, required=False)

        # Culture palette affinity check (soft W02 if outside own groups + universal basics, E04 if zero overlap)
        if stem in cultures and palette:
            own = culture_own_groups.get(stem, set())
            used_groups = [x for x in (g_grp, i_grp, m_grp, a_grp, mt_grp) if x is not None and x in palette]
            if own and used_groups and not any(g in own for g in used_groups):
                rep.err(
                    "E04",
                    stem,
                    f"culture skin '{stem}' uses none of its own culture palette groups ({sorted(own)[:6]}...)",
                )
            for g in used_groups:
                if own and g not in own and g not in UNIVERSAL_UI_GROUPS:
                    rep.warn(
                        "W02",
                        stem,
                        f"palette group '{g}' is valid in voxel_palette/requested_palette but not referenced in data/cultures/{stem}.json",
                    )

        # WCAG 2.1 contrast checks
        cr_ink = None
        cr_muted = None
        cr_accent = None
        cr_rot_ink = None
        if g_hex and i_hex:
            cr_ink = contrast_ratio(i_hex, g_hex)
            if cr_ink < MIN_BODY_CONTRAST:
                rep.err(
                    "E05",
                    stem,
                    f"body contrast ink ({i_hex}) on ground ({g_hex}) is {cr_ink:.2f}:1, below {MIN_BODY_CONTRAST:.1f}:1 WCAG AA",
                )
        if g_hex and m_hex:
            cr_muted = contrast_ratio(m_hex, g_hex)
            if cr_muted < MIN_BODY_CONTRAST:
                rep.err(
                    "E05",
                    stem,
                    f"secondary contrast ink_muted ({m_hex}) on ground ({g_hex}) is {cr_muted:.2f}:1, below {MIN_BODY_CONTRAST:.1f}:1 WCAG AA",
                )
        if g_hex and a_hex:
            cr_accent = contrast_ratio(a_hex, g_hex)
            if cr_accent < MIN_ACCENT_ERROR_CONTRAST:
                rep.err(
                    "E05",
                    stem,
                    f"accent contrast accent ({a_hex}) on ground ({g_hex}) is {cr_accent:.2f}:1, below {MIN_ACCENT_ERROR_CONTRAST:.1f}:1 WCAG AA large/UI floor",
                )
            elif cr_accent < MIN_BODY_CONTRAST:
                rep.warn(
                    "W03",
                    stem,
                    f"accent contrast accent ({a_hex}) on ground ({g_hex}) is {cr_accent:.2f}:1 (< 4.5:1 for normal-size accent text)",
                )
        if rg_hex and i_hex:
            cr_rot_ink = contrast_ratio(i_hex, rg_hex)
            if cr_rot_ink < MIN_BODY_CONTRAST:
                rep.err(
                    "E05",
                    stem,
                    f"rot_ground contrast ink ({i_hex}) on rot_ground ({rg_hex}) is {cr_rot_ink:.2f}:1, below {MIN_BODY_CONTRAST:.1f}:1 WCAG AA",
                )
        if rg_hex and m_hex:
            cr_rot_m = contrast_ratio(m_hex, rg_hex)
            if cr_rot_m < MIN_BODY_CONTRAST:
                rep.err(
                    "E05",
                    stem,
                    f"rot_ground contrast ink_muted ({m_hex}) on rot_ground ({rg_hex}) is {cr_rot_m:.2f}:1, below {MIN_BODY_CONTRAST:.1f}:1 WCAG AA",
                )

        rep.summary_rows.append({
            "id": stem,
            "register": reg,
            "material": mat_kind,
            "frame_kind": fk,
            "radius": rad,
            "margin_px": mpx,
            "ground": f"{g_grp}:{g_hex}" if g_grp and g_hex else "",
            "ink": f"{i_grp}:{i_hex}" if i_grp and i_hex else "",
            "ink_muted": f"{m_grp}:{m_hex}" if m_grp and m_hex else "",
            "accent": f"{a_grp}:{a_hex}" if a_grp and a_hex else "",
            "metal": f"{mt_grp}:{mt_hex}" if mt_grp and mt_hex else "",
            "contrast_ink": round(cr_ink, 2) if cr_ink is not None else None,
            "contrast_muted": round(cr_muted, 2) if cr_muted is not None else None,
            "contrast_accent": round(cr_accent, 2) if cr_accent is not None else None,
            "contrast_rot_ink": round(cr_rot_ink, 2) if cr_rot_ink is not None else None,
            "display_font": doc.get("display_font", ""),
        })

    return rep


# ----------------------------------------------------------------------------------------------- render
def render_markdown(rep: Report, skins_dir: str, cultures_dir: str, palette_path: str | None) -> str:
    lines = [
        "# UI Skin Lint Report",
        "",
        f"- **Skins:** `{skins_dir}` ({len(rep.summary_rows)} parsed)",
        f"- **Cultures:** `{cultures_dir}`",
        f"- **Palette source:** `{palette_path or '(requested_palette only)'}`",
        f"- **Findings:** {len(rep.errors)} errors, {len(rep.warnings)} warnings, {len(rep.info)} info",
        "",
        "## Skin Contrast & Palette Matrix",
        "",
        "| Skin | Register | Material | Frame | Ground | Ink | Ink CR | Muted CR | Accent CR | Margin | Radius |",
        "|---|---|---|---|---|---|---:|---:|---:|---:|---:|",
    ]
    for r in rep.summary_rows:
        ci = f"{r['contrast_ink']:.2f}:1" if r["contrast_ink"] is not None else "-"
        cm = f"{r['contrast_muted']:.2f}:1" if r["contrast_muted"] is not None else "-"
        ca = f"{r['contrast_accent']:.2f}:1" if r["contrast_accent"] is not None else "-"
        lines.append(
            f"| `{r['id']}` | {r['register']} | {r['material']} | {r['frame_kind']} | "
            f"`{r['ground']}` | `{r['ink']}` | {ci} | {cm} | {ca} | {r['margin_px']} px | {r['radius']} px |"
        )
    if rep.errors:
        lines += ["", "## Errors", ""]
        for code, skin, msg in rep.errors:
            lines.append(f"- **{code}** `{skin}`: {msg}")
    if rep.warnings:
        lines += ["", "## Warnings", ""]
        for code, skin, msg in rep.warnings:
            lines.append(f"- **{code}** `{skin}`: {msg}")
    if rep.info:
        lines += ["", "## Info", ""]
        for code, skin, msg in rep.info:
            lines.append(f"- **{code}** `{skin}`: {msg}")
    lines.append("")
    return "\n".join(lines)


def to_json_dict(rep: Report, skins_dir: str, cultures_dir: str, palette_path: str | None) -> dict:
    return {
        "tool_version": TOOL_VERSION,
        "skins_dir": skins_dir,
        "cultures_dir": cultures_dir,
        "palette_path": palette_path,
        "counts": {
            "skins": len(rep.summary_rows),
            "errors": len(rep.errors),
            "warnings": len(rep.warnings),
            "info": len(rep.info),
        },
        "skins": rep.summary_rows,
        "findings": [
            {"severity": sev, "code": code, "skin": skin, "message": msg}
            for sev, bucket in (("error", rep.errors), ("warn", rep.warnings), ("info", rep.info))
            for code, skin, msg in bucket
        ],
    }


def main(argv: list[str] | None = None) -> int:
    ap = argparse.ArgumentParser(description="Lint RealmGDX UI skin JSON files (JOB-036).")
    ap.add_argument("--skins", default="data/themes/fantasy/ui", help="directory of UI skin JSON files")
    ap.add_argument("--cultures", default="data/cultures", help="directory of culture JSON files")
    ap.add_argument("--palette", default=None, help="path to game/world/voxel_palette.gd (auto-detected if omitted)")
    ap.add_argument("--out", default=None, help="optional path to write a Markdown report")
    ap.add_argument("--json", default=None, help="optional path to write a JSON report")
    ap.add_argument("--strict", action="store_true", help="exit 1 if any error is found")
    args = ap.parse_args(argv)

    try:
        cultures, req_palette = load_cultures_and_requested_palette(args.cultures)
        palette_path = args.palette if args.palette is not None else resolve_default_palette_path(args.cultures, args.skins)
        palette: dict[str, list[str]] = {}
        if palette_path is not None:
            palette.update(load_voxel_palette(palette_path))
        palette.update(req_palette)
        skin_rows = load_skins_dir(args.skins)
    except InputError as exc:
        print(f"ui_skin_lint: {exc}", file=sys.stderr)
        return 2

    rep = check_skins(skin_rows, cultures, palette)

    if args.out:
        out_dir = os.path.dirname(os.path.abspath(args.out))
        if out_dir:
            os.makedirs(out_dir, exist_ok=True)
        with open(args.out, "w", encoding="utf-8", newline="\n") as fh:
            fh.write(render_markdown(rep, args.skins, args.cultures, palette_path))
    if args.json:
        js_dir = os.path.dirname(os.path.abspath(args.json))
        if js_dir:
            os.makedirs(js_dir, exist_ok=True)
        with open(args.json, "w", encoding="utf-8", newline="\n") as fh:
            json.dump(to_json_dict(rep, args.skins, args.cultures, palette_path), fh, indent=2)
            fh.write("\n")

    for code, skin, msg in rep.errors:
        print(f"ERROR {code} [{skin}]: {msg}")
    for code, skin, msg in rep.warnings:
        print(f"WARN  {code} [{skin}]: {msg}")
    print(
        f"ui_skin_lint: {len(rep.summary_rows)} skins checked "
        f"({len(cultures)} cultures + {len(SPECIAL_SKINS)} special); "
        f"{len(rep.errors)} errors, {len(rep.warnings)} warnings, {len(rep.info)} info"
    )
    if args.strict and rep.errors:
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
