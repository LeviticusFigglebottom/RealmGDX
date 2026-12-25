#!/usr/bin/env python3
"""Audio coverage audit and request-list validator (OFFLOAD JOB-034, docs/AUDIO_COVERAGE.md).

Cross-references what can happen in RealmGDX (weapon families and armour materials in data/combat/**,
spell schools and forms in data/magic/**, MatterSim reactions in data/magic/interactions.json,
surface cues in spikes/m4_dungeon/surfaces/material_audio.gd, monster body plans in
data/monsters/bodies.json plus humanoid, biome families in data/biomes/_index.json, and core UI
cues) against game/audio/sounds.json, on-disk audio assets in game/audio/**, and the prioritized
generation queue in data/audio/sound_requests.json.

Errors (fail --strict):
  E01 missing on-disk audio asset for a sounds.json entry
  E02 duplicate sound name inside sounds.json or inside sound_requests.json
  E03 name collision between sound_requests.json and game/audio/sounds.json
  E04 schema error (missing/invalid required fields, bad name/kind/category/priority/covers)
  E05 non-positive or out-of-bounds duration (`seconds`) for the sound's kind
  E06 prompt hygiene failure in sound_requests.json ("no music", "loopable"/"seamless loop", etc.)
  E07 uncovered weapon family phase (swing/hit/block/parry) or armour material
  E08 uncovered spell school phase (cast/impact)
  E09 uncovered body type phase (hurt/death, including humanoid)
  E10 uncovered MatterSim reaction
  E11 uncovered biome family ambience or required UI cue
  E12 invalid or unknown coverage tag in `covers` (or non-ambience covering a biome family)

Warnings (reported, never fail):
  W01 orphan audio file on disk under --assets not listed in sounds.json (or a sibling *_sounds.json)
  W02 sound_requests.json is not ordered in non-decreasing priority (1 -> 2 -> 3)
  W03 requested sound name collides with a variant base cue in sounds.json

Info (backlog and legacy audit notes, never fail):
  I01 secondary material_audio.gd surface cue deferred to a later batch
  I02 spell form without an explicit form tag mapping
  I03 legacy sounds.json prompt hygiene notes (informational only; game/audio/sounds.json is read-only)

Read-only on all game/**, spikes/**, and data/** inputs. Python 3.11+ standard library only.
Exit codes:
  0  report written (and, with --strict, zero errors)
  1  --strict and at least one error
  2  inputs could not be loaded (missing or malformed JSON)
"""
from __future__ import annotations

import argparse
import collections
import json
import os
import re
import sys

TOOL_VERSION = "1.0"

KIND_FOLDER = {
    "music": "music",
    "amb": "amb",
    "loop": "sfx",
    "sfx": "sfx",
}

SECONDS_BOUNDS = {
    "sfx": (0.1, 10.0),
    "loop": (2.0, 30.0),
    "amb": (10.0, 60.0),
    "music": (30.0, 300.0),
}

VALID_CATEGORIES = ("combat", "magic", "matter", "surface", "actor", "biome", "ui")
VALID_PRIORITIES = (1, 2, 3)
WEAPON_PHASES = ("swing", "hit", "block", "parry")
SPELL_PHASES = ("cast", "impact")
BODY_PHASES = ("hurt", "death")

REQUIRED_MATTER_REACTIONS = (
    "ignition",
    "fire_spread",
    "quench_steam",
    "freeze",
    "electric_arc",
    "corrosion",
    "sanctity_ward",
)

REQUIRED_UI_CUES = (
    "panel_open",
    "panel_close",
    "hover_click",
    "parchment_turn",
    "coin_clink",
    "toast_notice",
    "level_unlock",
)

# Fallback surface cue map matching spikes/m4_dungeon/surfaces/material_audio.gd SURFACE_SFX.
DEFAULT_SURFACE_SFX = {
    "STONE": {"step": "step_stone", "land": "land_stone", "hit": "impact_stone"},
    "WOOD": {"step": "step_wood", "land": "land_wood", "hit": "impact_wood"},
    "SOIL": {"step": "step_dirt", "land": "land_dirt", "hit": "impact_dirt"},
    "MUD": {"step": "step_mud", "land": "land_mud", "hit": "impact_mud"},
    "METAL": {"step": "step_metal", "land": "land_metal", "hit": "clang_metal"},
    "GLASS": {"step": "step_glass", "land": "land_glass", "hit": "clink_glass"},
    "CLOTH": {"step": "step_cloth", "land": "land_cloth", "hit": "thud_cloth"},
    "GRASS": {"step": "step_grass", "land": "land_grass", "hit": "rustle_leaf"},
    "SEEP": {"step": "step_water", "land": "splash", "hit": "splash"},
}

# Known semantic coverage already satisfied by legacy game/audio/sounds.json entries.
EXISTING_SEMANTIC_COVERS = {
    "page_turn": ["ui:parchment_turn"],
    "amb_hall": ["biome:subterranean"],
    "amb_tunnel": ["biome:subterranean"],
    "amb_crypt": ["biome:subterranean"],
    "amb_drains": ["biome:subterranean"],
}

NAME_RE = re.compile(r"^[a-z][a-z0-9_]*$")
VARIANT_SUFFIX_RE = re.compile(r"_\d+$")
AUDIO_EXTS = (".mp3", ".ogg", ".wav")
SURFACE_LINE_RE = re.compile(
    r"VoxelPalette\.Surface\.([A-Z0-9_]+)\s*:\s*\{([^}]*)\}"
)
SURFACE_ACTION_RE = re.compile(r"(step|land|hit)\s*=\s*&\"([a-z0-9_]+)\"")


class InputError(Exception):
    pass


class Report:
    def __init__(self) -> None:
        self.errors: list[tuple[str, str, str]] = []
        self.warnings: list[tuple[str, str, str]] = []
        self.info: list[tuple[str, str, str]] = []

    def err(self, code: str, item: str, msg: str) -> None:
        self.errors.append((code, item, msg))

    def warn(self, code: str, item: str, msg: str) -> None:
        self.warnings.append((code, item, msg))

    def note(self, code: str, item: str, msg: str) -> None:
        self.info.append((code, item, msg))


# --------------------------------------------------------------------------- loading
def load_json(path: str):
    try:
        with open(path, encoding="utf-8") as f:
            return json.load(f)
    except FileNotFoundError:
        raise InputError(f"missing file: {path}")
    except (json.JSONDecodeError, UnicodeDecodeError) as e:
        raise InputError(f"malformed JSON in {path}: {e}")


def load_json_optional(path: str):
    if not os.path.exists(path):
        return None
    return load_json(path)


def base_cue(name: str) -> str:
    """Strip trailing _1, _2... variant suffix, matching DungeonAudio.setup()."""
    if "_" not in name:
        return name
    head, tail = name.rsplit("_", 1)
    if head and tail.isdigit():
        return head
    return name


def parse_surface_audio(gd_path: str | None, repo_root: str | None = None) -> tuple[dict[str, dict[str, str]], str]:
    """Extract SURFACE_SFX table from material_audio.gd, falling back to DEFAULT_SURFACE_SFX."""
    if gd_path and os.path.exists(gd_path):
        try:
            with open(gd_path, encoding="utf-8") as f:
                text = f.read()
        except OSError as e:
            raise InputError(f"cannot read surface script {gd_path}: {e}")
        parsed: dict[str, dict[str, str]] = {}
        for m in SURFACE_LINE_RE.finditer(text):
            surf = m.group(1)
            body = m.group(2)
            actions = {am.group(1): am.group(2) for am in SURFACE_ACTION_RE.finditer(body)}
            if actions:
                parsed[surf] = actions
        if parsed:
            label = gd_path
            if repo_root:
                try:
                    rel = os.path.relpath(os.path.abspath(gd_path), os.path.abspath(repo_root))
                    if not rel.startswith(".."):
                        label = rel
                except ValueError:
                    pass
            return parsed, label.replace("\\", "/")
    return {k: dict(v) for k, v in DEFAULT_SURFACE_SFX.items()}, "built-in fallback (material_audio.gd not found)"


def gather_sources(data_dir: str, surfaces_path: str | None = None) -> dict:
    """Read game registries dynamically from data/** and material_audio.gd."""
    # 1. Combat: weapon families, weapons, armour materials, hit zones, feedback
    fam_doc = load_json(os.path.join(data_dir, "combat", "families.json"))
    weapon_families = [
        f["id"] for f in (fam_doc.get("families") or [])
        if isinstance(f, dict) and isinstance(f.get("id"), str)
    ]

    weapons_doc = load_json_optional(os.path.join(data_dir, "combat", "weapons.json")) or {}
    weapon_counts = {
        sec: len(weapons_doc.get(sec) or [])
        for sec in ("melee", "ranged", "thrown", "ammo")
    }

    gmat_doc = load_json(os.path.join(data_dir, "combat", "gear_materials.json"))
    armour_materials = ["flesh"]
    for m in gmat_doc.get("materials") or []:
        if not isinstance(m, dict) or not isinstance(m.get("id"), str):
            continue
        used_for = [u for u in (m.get("used_for") or []) if isinstance(u, str)]
        if any(("armour" in u or u == "shields") for u in used_for):
            armour_materials.append(m["id"])

    hz_doc = load_json_optional(os.path.join(data_dir, "combat", "hit_zones.json")) or {}
    hit_zones = [
        z["id"] for z in (hz_doc.get("zones") or [])
        if isinstance(z, dict) and isinstance(z.get("id"), str)
    ]

    fb_doc = load_json_optional(os.path.join(data_dir, "combat", "feedback.json")) or {}
    feedback_examples = list(((fb_doc.get("sounds") or {}).get("examples") or []))

    # 2. Magic: spell schools (substances.json or fallback schools.json), forms, interactions
    sub_path = os.path.join(data_dir, "magic", "substances.json")
    alt_schools_path = os.path.join(data_dir, "magic", "schools.json")
    spell_schools: list[dict] = []
    if os.path.exists(sub_path):
        sub_doc = load_json(sub_path)
        for s in sub_doc.get("substances") or []:
            if isinstance(s, dict) and isinstance(s.get("id"), str):
                spell_schools.append({
                    "id": s["id"],
                    "school": s.get("school", f"school.{s['id']}"),
                    "rollout": s.get("rollout", "unknown"),
                })
        magic_source = "magic/substances.json"
    elif os.path.exists(alt_schools_path):
        sch_doc = load_json(alt_schools_path)
        raw = sch_doc.get("schools")
        if isinstance(raw, list):
            for s in raw:
                if isinstance(s, dict) and isinstance(s.get("id"), str):
                    spell_schools.append({
                        "id": s["id"],
                        "school": s.get("school", f"school.{s['id']}"),
                        "rollout": s.get("rollout", "unknown"),
                    })
        elif isinstance(raw, dict):
            for sid, s in raw.items():
                if isinstance(s, dict):
                    spell_schools.append({
                        "id": sid,
                        "school": s.get("school", f"school.{sid}"),
                        "rollout": s.get("rollout", "unknown"),
                    })
        magic_source = "magic/schools.json"
    else:
        raise InputError(f"missing spell schools file: {sub_path} (or {alt_schools_path})")

    forms_doc = load_json_optional(os.path.join(data_dir, "magic", "forms.json")) or {}
    spell_forms = [
        f["id"] for f in (forms_doc.get("forms") or [])
        if isinstance(f, dict) and isinstance(f.get("id"), str)
    ]

    inter_doc = load_json_optional(os.path.join(data_dir, "magic", "interactions.json")) or {}
    interactions = [
        i["id"] for i in (inter_doc.get("interactions") or [])
        if isinstance(i, dict) and isinstance(i.get("id"), str)
    ]

    # 3. Monsters: body plans + humanoid, archetype usage counts
    bodies_doc = load_json(os.path.join(data_dir, "monsters", "bodies.json"))
    plans_raw = bodies_doc.get("plans") or {}
    if isinstance(plans_raw, dict):
        monster_bodies = list(plans_raw.keys())
    elif isinstance(plans_raw, list):
        monster_bodies = [p["id"] for p in plans_raw if isinstance(p, dict) and isinstance(p.get("id"), str)]
    else:
        monster_bodies = []
    body_types = ["humanoid"] + [b for b in monster_bodies if b != "humanoid"]

    arch_doc = load_json_optional(os.path.join(data_dir, "monsters", "archetypes.json")) or {}
    arch_by_body: dict[str, int] = collections.Counter()
    for a in (arch_doc.get("archetypes") or {}).values():
        if isinstance(a, dict) and isinstance(a.get("body"), str):
            arch_by_body[a["body"]] += 1

    # 4. Biomes: families & surface vs underground
    bidx_doc = load_json(os.path.join(data_dir, "biomes", "_index.json"))
    biome_families: dict[str, dict] = {}
    biome_count = 0
    for b in bidx_doc.get("biomes") or []:
        if not isinstance(b, dict) or not isinstance(b.get("family"), str):
            continue
        biome_count += 1
        fam = b["family"]
        layer = b.get("layer", "surface")
        entry = biome_families.setdefault(fam, {"biomes": [], "layers": set()})
        if isinstance(b.get("id"), str):
            entry["biomes"].append(b["id"])
        entry["layers"].add(layer)
    for fam, info in biome_families.items():
        info["layers"] = sorted(info["layers"])
        info["outdoor"] = "surface" in info["layers"]

    # 5. Material surfaces (material_audio.gd)
    repo_root = os.path.dirname(os.path.abspath(data_dir))
    if surfaces_path is None:
        candidate = os.path.join(
            repo_root,
            "spikes", "m4_dungeon", "surfaces", "material_audio.gd",
        )
        surfaces_path = candidate if os.path.exists(candidate) else None
    surface_sfx, surface_source = parse_surface_audio(surfaces_path, repo_root=repo_root)
    surface_cues: list[str] = []
    seen_sc: set[str] = set()
    for surf in surface_sfx:
        for act in ("step", "land", "hit"):
            cue = surface_sfx[surf].get(act)
            if cue and cue not in seen_sc:
                seen_sc.add(cue)
                surface_cues.append(cue)

    return {
        "weapon_families": weapon_families,
        "weapon_counts": weapon_counts,
        "armour_materials": armour_materials,
        "hit_zones": hit_zones,
        "feedback_examples": feedback_examples,
        "spell_schools": spell_schools,
        "magic_source": magic_source,
        "spell_forms": spell_forms,
        "interactions": interactions,
        "body_types": body_types,
        "archetypes_by_body": dict(arch_by_body),
        "biome_families": biome_families,
        "biome_count": biome_count,
        "surface_sfx": surface_sfx,
        "surface_cues": surface_cues,
        "surface_source": surface_source,
        "matter_reactions": list(REQUIRED_MATTER_REACTIONS),
        "ui_cues": list(REQUIRED_UI_CUES),
    }


# --------------------------------------------------------------------------- validation
def _is_number(v) -> bool:
    return isinstance(v, (int, float)) and not isinstance(v, bool)


def _check_seconds(rep: Report, where: str, name: str, kind: str, sec) -> None:
    if not _is_number(sec) or sec <= 0:
        rep.err("E05", name, f"{where}: `seconds` must be a positive number (got {sec!r})")
        return
    bounds = SECONDS_BOUNDS.get(kind)
    if bounds:
        lo, hi = bounds
        if not (lo <= float(sec) <= hi):
            rep.err("E05", name, f"{where}: `seconds`={sec} out of bounds [{lo}, {hi}] for kind '{kind}'")


def _check_prompt_hygiene(rep: Report, name: str, kind: str, prompt: str) -> None:
    low = prompt.lower()
    if kind in ("sfx", "loop", "amb"):
        if "no music" not in low:
            rep.err("E06", name, f"sound_requests prompt for kind '{kind}' must include 'no music'")
    if kind in ("amb", "loop"):
        if "loopable" not in low and "seamless loop" not in low:
            rep.err(
                "E06",
                name,
                f"sound_requests prompt for looping kind '{kind}' must include 'loopable' or 'seamless loop'",
            )
    if kind == "music":
        if "no vocals" not in low and "instrumental" not in low:
            rep.err("E06", name, "sound_requests prompt for kind 'music' must include 'no vocals' or 'instrumental'")
        if "loop" not in low:
            rep.err("E06", name, "sound_requests prompt for kind 'music' must specify seamless looping")


def sibling_manifests(sounds_path: str) -> dict[str, dict]:
    """`*_sounds.json` files beside sounds.json (sorted by name), parsed; unreadable ones are skipped."""
    out: dict[str, dict] = {}
    d = os.path.dirname(os.path.abspath(sounds_path))
    if not os.path.isdir(d):
        return out
    for fn in sorted(os.listdir(d)):
        if fn.endswith("_sounds.json") and fn != os.path.basename(sounds_path):
            try:
                doc = load_json(os.path.join(d, fn))
            except InputError:
                continue
            if isinstance(doc, dict):
                out[fn] = doc
    return out


def scan_existing_assets(sounds_doc: dict, assets_dir: str, rep: Report, extra_docs: dict | None = None) -> dict:
    """Validate game/audio/sounds.json and cross-check on-disk files under --assets."""
    raw_sounds = sounds_doc.get("sounds")
    if not isinstance(raw_sounds, list):
        raise InputError("sounds.json must contain a 'sounds' list")

    by_name: dict[str, dict] = {}
    base_to_names: dict[str, list[str]] = collections.defaultdict(list)
    by_kind: dict[str, int] = collections.Counter()
    expected_files: set[str] = set()
    missing_assets: list[str] = []
    legacy_no_music: list[str] = []
    legacy_no_loop: list[str] = []

    for idx, entry in enumerate(raw_sounds):
        if not isinstance(entry, dict):
            rep.err("E04", f"sounds[{idx}]", "sounds.json entry is not an object")
            continue
        name = entry.get("name")
        kind = entry.get("kind")
        sec = entry.get("seconds")
        prompt = entry.get("prompt")

        if not isinstance(name, str) or not NAME_RE.match(name):
            rep.err("E04", f"sounds[{idx}]", f"sounds.json invalid name {name!r}")
            continue
        if name in by_name:
            rep.err("E02", name, "duplicate sound name in sounds.json")
            continue
        if kind not in KIND_FOLDER:
            rep.err("E04", name, f"sounds.json invalid kind {kind!r}")
            continue
        _check_seconds(rep, "sounds.json", name, kind, sec)
        if not isinstance(prompt, str) or not prompt.strip():
            rep.err("E04", name, "sounds.json prompt must be a non-empty string")
        else:
            low = prompt.lower()
            if kind in ("sfx", "loop", "amb") and "no music" not in low:
                legacy_no_music.append(name)
            if kind in ("amb", "loop") and "loopable" not in low and "seamless loop" not in low:
                legacy_no_loop.append(name)

        by_name[name] = entry
        by_kind[kind] += 1
        base_to_names[base_cue(name)].append(name)

        rel_expected = f"{KIND_FOLDER[kind]}/{name}.mp3"
        expected_files.add(rel_expected)
        full_expected = os.path.join(assets_dir, KIND_FOLDER[kind], f"{name}.mp3")
        if not os.path.isfile(full_expected):
            missing_assets.append(rel_expected)
            rep.err("E01", name, f"missing on-disk audio asset: {rel_expected}")

    # Sibling cue manifests (`*_sounds.json` beside sounds.json, e.g. mount_sounds.json): their own cues, kept out of
    # the pinned sounds.json catalog. Same schema checks; their files are expected on disk (not orphans).
    extra_names: dict[str, str] = {}
    extra_covers: dict[str, list[str]] = {}    # what a sibling's cue answers for, if its file is there
    for doc_name, doc in (extra_docs or {}).items():
        raw_extra = doc.get("sounds") if isinstance(doc, dict) else None
        if not isinstance(raw_extra, list):
            rep.err("E04", doc_name, "sibling manifest must contain a 'sounds' list")
            continue
        for idx, entry in enumerate(raw_extra):
            name = entry.get("name") if isinstance(entry, dict) else None
            kind = entry.get("kind") if isinstance(entry, dict) else None
            if not isinstance(name, str) or not NAME_RE.match(name):
                rep.err("E04", f"{doc_name}[{idx}]", f"invalid name {name!r}")
                continue
            if name in by_name or name in extra_names:
                rep.err("E02", name, f"duplicate sound name ({doc_name})")
                continue
            if kind not in KIND_FOLDER:
                rep.err("E04", name, f"{doc_name}: invalid kind {kind!r}")
                continue
            why = entry.get("long_because")        # a one-shot over the bound says why in its own row, up to 30 s
            if kind == "sfx" and isinstance(why, str) and why.strip() and _is_number(entry.get("seconds")) and entry["seconds"] <= 30.0:
                pass
            else:
                _check_seconds(rep, doc_name, name, kind, entry.get("seconds"))
            prompt = entry.get("prompt")
            if not isinstance(prompt, str) or not prompt.strip():
                rep.err("E04", name, f"{doc_name}: prompt must be a non-empty string")
            extra_names[name] = doc_name
            ext = entry.get("ext", "mp3")          # "ogg" where a loop must have no gap: an MP3's encoder pads its ends
            if ext not in ("mp3", "ogg"):
                rep.err("E04", name, f"{doc_name}: invalid ext {ext!r}")
                continue
            rel_expected = f"{KIND_FOLDER[kind]}/{name}.{ext}"
            expected_files.add(rel_expected)
            if not os.path.isfile(os.path.join(assets_dir, KIND_FOLDER[kind], f"{name}.{ext}")):
                missing_assets.append(rel_expected)
                rep.err("E01", name, f"missing on-disk audio asset: {rel_expected} ({doc_name})")
            else:
                covers = entry.get("covers")
                extra_covers[name] = [t for t in covers if isinstance(t, str)] if isinstance(covers, list) else []

    # Walk --assets to detect orphan audio files
    on_disk: set[str] = set()
    if os.path.isdir(assets_dir):
        for dp, _, fns in os.walk(assets_dir):
            for fn in fns:
                if fn.lower().endswith(AUDIO_EXTS):
                    rel = os.path.relpath(os.path.join(dp, fn), assets_dir).replace("\\", "/")
                    on_disk.add(rel)
    else:
        rep.err("E01", assets_dir, f"assets directory not found: {assets_dir}")

    orphans = sorted(on_disk - expected_files)
    for rel in orphans:
        rep.warn("W01", rel, "orphan audio file on disk not listed in sounds.json")
    if legacy_no_music:
        rep.note(
            "I03",
            "sounds.json:no_music",
            f"{len(legacy_no_music)} legacy non-music entries in sounds.json omit 'no music' (read-only baseline)",
        )
    if legacy_no_loop:
        rep.note(
            "I03",
            "sounds.json:loopable",
            f"{len(legacy_no_loop)} legacy looping entries in sounds.json omit 'loopable' (read-only baseline)",
        )

    return {
        "entries": by_name,
        "base_to_names": dict(base_to_names),
        "by_kind": dict(by_kind),
        "on_disk_count": len(on_disk),
        "missing_assets": sorted(missing_assets),
        "orphan_assets": orphans,
        "extra_entries": extra_names,
        "extra_covers": extra_covers,
    }


def validate_requests(
    requests_doc: dict | None,
    existing: dict,
    src: dict,
    rep: Report,
) -> dict:
    """Validate data/audio/sound_requests.json schema, names, collisions, hygiene, and covers."""
    if requests_doc is None:
        return {
            "present": False,
            "entries": {},
            "order": [],
            "by_kind": {},
            "by_category": {},
            "by_priority": {},
        }

    raw_sounds = requests_doc.get("sounds")
    if not isinstance(raw_sounds, list):
        raise InputError("sound_requests.json must contain a 'sounds' list")

    valid_weapon_fams = set(src["weapon_families"])
    valid_armour_mats = set(src["armour_materials"])
    valid_schools = {s["id"] for s in src["spell_schools"]}
    valid_forms = set(src["spell_forms"])
    valid_bodies = set(src["body_types"])
    valid_biomes = set(src["biome_families"])
    valid_surfaces = set(src["surface_cues"])
    valid_matter = set(src["matter_reactions"])
    valid_ui = set(src["ui_cues"])

    by_name: dict[str, dict] = {}
    order: list[str] = []
    by_kind: dict[str, int] = collections.Counter()
    by_category: dict[str, int] = collections.Counter()
    by_priority: dict[int, int] = collections.Counter()
    last_priority = 0
    order_warned = False

    existing_names = set(existing["entries"])
    existing_bases = set(existing["base_to_names"])

    for idx, entry in enumerate(raw_sounds):
        if not isinstance(entry, dict):
            rep.err("E04", f"requests[{idx}]", "sound_requests.json entry is not an object")
            continue
        name = entry.get("name")
        kind = entry.get("kind")
        sec = entry.get("seconds")
        prompt = entry.get("prompt")
        cat = entry.get("category")
        prio = entry.get("priority")
        covers = entry.get("covers")
        influence = entry.get("influence")

        if not isinstance(name, str) or not NAME_RE.match(name):
            rep.err("E04", f"requests[{idx}]", f"invalid request name {name!r} (must match ^[a-z][a-z0-9_]*$)")
            continue
        if name in by_name:
            rep.err("E02", name, "duplicate sound name inside sound_requests.json")
            continue
        if name in existing_names:
            rep.err("E03", name, "name collides with an existing entry in game/audio/sounds.json")
        elif base_cue(name) in existing_bases and not VARIANT_SUFFIX_RE.search(name):
            rep.warn("W03", name, f"base cue '{base_cue(name)}' already exists as a variant group in sounds.json")

        if kind not in KIND_FOLDER:
            rep.err("E04", name, f"invalid kind {kind!r} (expected one of {', '.join(KIND_FOLDER)})")
        else:
            _check_seconds(rep, "sound_requests.json", name, kind, sec)

        if not isinstance(prompt, str) or not prompt.strip():
            rep.err("E04", name, "prompt must be a non-empty string")
        elif kind in KIND_FOLDER:
            _check_prompt_hygiene(rep, name, kind, prompt)

        if cat not in VALID_CATEGORIES:
            rep.err("E04", name, f"invalid category {cat!r} (expected one of {', '.join(VALID_CATEGORIES)})")

        if isinstance(prio, bool) or prio not in VALID_PRIORITIES:
            rep.err("E04", name, f"invalid priority {prio!r} (expected integer 1, 2, or 3)")
        else:
            if prio < last_priority and not order_warned:
                rep.warn("W02", name, f"priority {prio} appears after priority {last_priority} (keep most-heard first)")
                order_warned = True
            last_priority = max(last_priority, prio)

        if influence is not None:
            if not _is_number(influence) or not (0.0 < float(influence) <= 1.0):
                rep.err("E04", name, f"invalid influence {influence!r} (expected number in (0, 1])")

        if not isinstance(covers, list) or not covers or not all(isinstance(c, str) and c.strip() for c in covers):
            rep.err("E04", name, "`covers` must be a non-empty list of coverage tags")
        else:
            for tag in covers:
                _validate_cover_tag(
                    rep, name, kind, tag,
                    valid_weapon_fams, valid_armour_mats, valid_schools, valid_forms,
                    valid_bodies, valid_biomes, valid_surfaces, valid_matter, valid_ui,
                )

        by_name[name] = entry
        order.append(name)
        if kind in KIND_FOLDER:
            by_kind[kind] += 1
        if cat in VALID_CATEGORIES:
            by_category[cat] += 1
        if not isinstance(prio, bool) and prio in VALID_PRIORITIES:
            by_priority[prio] += 1

    return {
        "present": True,
        "entries": by_name,
        "order": order,
        "by_kind": dict(by_kind),
        "by_category": dict(by_category),
        "by_priority": dict(sorted(by_priority.items())),
    }


def _validate_cover_tag(
    rep: Report,
    name: str,
    kind: str | None,
    tag: str,
    valid_weapon_fams: set[str],
    valid_armour_mats: set[str],
    valid_schools: set[str],
    valid_forms: set[str],
    valid_bodies: set[str],
    valid_biomes: set[str],
    valid_surfaces: set[str],
    valid_matter: set[str],
    valid_ui: set[str],
) -> None:
    parts = tag.split(":")
    head = parts[0]
    if head == "weapon":
        if len(parts) != 3 or parts[1] not in valid_weapon_fams or parts[2] not in WEAPON_PHASES:
            rep.err("E12", name, f"invalid weapon cover tag '{tag}' (expected weapon:<family>:<swing|hit|block|parry>)")
    elif head == "armour":
        if len(parts) != 2 or parts[1] not in valid_armour_mats:
            rep.err("E12", name, f"unknown armour material in cover tag '{tag}'")
    elif head == "spell":
        if len(parts) != 3 or parts[1] not in valid_schools or parts[2] not in SPELL_PHASES:
            rep.err("E12", name, f"invalid spell cover tag '{tag}' (expected spell:<school>:<cast|impact>)")
    elif head == "spell_form":
        if len(parts) != 2 or parts[1] not in valid_forms:
            rep.err("E12", name, f"unknown spell form in cover tag '{tag}'")
    elif head == "matter":
        if len(parts) != 2 or parts[1] not in valid_matter:
            rep.err("E12", name, f"unknown MatterSim reaction in cover tag '{tag}'")
    elif head == "surface":
        if len(parts) != 2 or parts[1] not in valid_surfaces:
            rep.err("E12", name, f"unknown material_audio surface cue in cover tag '{tag}'")
    elif head == "body":
        if len(parts) != 3 or parts[1] not in valid_bodies or parts[2] not in BODY_PHASES:
            rep.err("E12", name, f"invalid body cover tag '{tag}' (expected body:<plan>:<hurt|death>)")
    elif head == "biome":
        if len(parts) != 2 or parts[1] not in valid_biomes:
            rep.err("E12", name, f"unknown biome family in cover tag '{tag}'")
        elif kind != "amb":
            rep.err("E12", name, f"biome ambience cover tag '{tag}' requires kind='amb' (got {kind!r})")
    elif head == "ui":
        if len(parts) != 2 or parts[1] not in valid_ui:
            rep.err("E12", name, f"unknown UI cue in cover tag '{tag}'")
    else:
        rep.err("E12", name, f"unknown cover tag prefix '{head}' in '{tag}'")


# --------------------------------------------------------------------------- coverage computation
def compute_coverage(src: dict, existing: dict, requests: dict, rep: Report) -> dict:
    """Compute existing vs requested coverage across every required and tracked domain."""
    existing_map: dict[str, list[str]] = collections.defaultdict(list)
    requested_map: dict[str, list[str]] = collections.defaultdict(list)

    # 1. Existing sounds.json coverage
    surface_set = set(src["surface_cues"])
    for name, entry in existing["entries"].items():
        bc = base_cue(name)
        if bc in surface_set:
            existing_map[f"surface:{bc}"].append(name)
        for tag in EXISTING_SEMANTIC_COVERS.get(name, ()):
            if tag.startswith("biome:") and entry.get("kind") != "amb":
                continue
            existing_map[tag].append(name)
        for tag in entry.get("covers") or []:
            if isinstance(tag, str):
                if tag.startswith("biome:") and entry.get("kind") != "amb":
                    continue
                existing_map[tag].append(name)

    # 1b. A surface cue may lie in a sibling manifest: SoundBank finds it on disk by that very name. It counts by its
    # name or by a `surface:` tag, and only while its file is there. Every other domain asks sounds.json alone, as before.
    for name, covers in existing.get("extra_covers", {}).items():
        for cue in sorted({base_cue(name)} | {t[len("surface:"):] for t in covers if t.startswith("surface:")}):
            if cue in surface_set and name not in existing_map[f"surface:{cue}"]:
                existing_map[f"surface:{cue}"].append(name)

    # 2. Requested sound_requests.json coverage
    for name in requests["order"]:
        entry = requests["entries"][name]
        kind = entry.get("kind")
        bc = base_cue(name)
        if bc in surface_set:
            requested_map[f"surface:{bc}"].append(name)
        for tag in entry.get("covers") or []:
            if isinstance(tag, str):
                if tag.startswith("biome:") and kind != "amb":
                    continue
                requested_map[tag].append(name)

    def dedupe(d: dict[str, list[str]]) -> dict[str, list[str]]:
        return {k: list(dict.fromkeys(v)) for k, v in d.items()}

    existing_map = dedupe(existing_map)
    requested_map = dedupe(requested_map)

    def eval_group(tags: list[str], err_code: str | None, info_code: str | None, label: str) -> dict:
        rows = []
        n_exist = 0
        n_req_only = 0
        n_uncov = 0
        for tag in tags:
            ex = existing_map.get(tag, [])
            rq = requested_map.get(tag, [])
            if ex:
                status = "existing"
                n_exist += 1
            elif rq:
                status = "requested"
                n_req_only += 1
            else:
                status = "uncovered"
                n_uncov += 1
                if err_code:
                    rep.err(err_code, tag, f"uncovered {label}: no entry in sounds.json or sound_requests.json")
                elif info_code:
                    rep.note(info_code, tag, f"deferred {label}: not in sounds.json or Batch 1 sound_requests.json")
            rows.append({"tag": tag, "status": status, "existing": ex, "requested": rq})
        return {
            "total": len(tags),
            "existing": n_exist,
            "requested_new": n_req_only,
            "combined": n_exist + n_req_only,
            "uncovered": n_uncov,
            "rows": rows,
        }

    weapon_tags = [f"weapon:{f}:{p}" for f in src["weapon_families"] for p in WEAPON_PHASES]
    armour_tags = [f"armour:{m}" for m in src["armour_materials"]]
    spell_tags = [f"spell:{s['id']}:{p}" for s in src["spell_schools"] for p in SPELL_PHASES]
    form_tags = [f"spell_form:{f}" for f in src["spell_forms"]]
    matter_tags = [f"matter:{r}" for r in src["matter_reactions"]]
    body_tags = [f"body:{b}:{p}" for b in src["body_types"] for p in BODY_PHASES]
    biome_tags = [f"biome:{fam}" for fam in sorted(src["biome_families"])]
    ui_tags = [f"ui:{u}" for u in src["ui_cues"]]
    surface_tags = [f"surface:{c}" for c in src["surface_cues"]]

    return {
        "weapon_phases": eval_group(weapon_tags, "E07", None, "weapon family phase"),
        "armour_materials": eval_group(armour_tags, "E07", None, "armour material hit"),
        "spell_schools": eval_group(spell_tags, "E08", None, "spell school phase"),
        "matter_reactions": eval_group(matter_tags, "E10", None, "MatterSim reaction"),
        "body_types": eval_group(body_tags, "E09", None, "creature body type hurt/death"),
        "biome_families": eval_group(biome_tags, "E11", None, "biome family ambience"),
        "ui_cues": eval_group(ui_tags, "E11", None, "UI cue"),
        "surfaces": eval_group(surface_tags, None, "I01", "material_audio.gd surface cue"),
        "spell_forms": eval_group(form_tags, None, "I02", "spell form mapping"),
    }


# --------------------------------------------------------------------------- report rendering
def _fmt_names(names: list[str]) -> str:
    return ", ".join(f"`{n}`" for n in names) if names else "—"


def render_markdown(
    src: dict,
    existing: dict,
    requests: dict,
    cov: dict,
    rep: Report,
    strict: bool,
) -> str:
    status = "FAIL" if (strict and rep.errors) else "PASS" if not rep.errors else "ERRORS (not strict)"
    lines = [
        f"# Audio coverage audit report (audio_audit {TOOL_VERSION})",
        "",
        f"**Status: {status}** — {len(rep.errors)} errors, {len(rep.warnings)} warnings, {len(rep.info)} info.",
        "",
        "## Asset inventory",
        "",
        f"- Existing `sounds.json`: **{len(existing['entries'])}** entries "
        f"({len(existing['base_to_names'])} base cues after `_1`/`_2` variant folding): "
        + ", ".join(f"{k} {existing['by_kind'].get(k, 0)}" for k in ("music", "amb", "loop", "sfx")),
        f"- On-disk audio files (`--assets`): **{existing['on_disk_count']}** "
        f"(missing: {len(existing['missing_assets'])}, orphan: {len(existing['orphan_assets'])})",
    ]
    if requests["present"]:
        lines.append(
            f"- Requested `sound_requests.json`: **{len(requests['entries'])}** sounds — "
            + ", ".join(f"{k} {requests['by_kind'].get(k, 0)}" for k in ("sfx", "loop", "amb", "music")
                        if requests["by_kind"].get(k, 0))
            + "; by priority: "
            + ", ".join(f"P{p}={requests['by_priority'].get(p, 0)}" for p in VALID_PRIORITIES)
        )
        lines.append(
            "- Requested by category: "
            + ", ".join(f"{c} {requests['by_category'].get(c, 0)}" for c in VALID_CATEGORIES
                        if requests["by_category"].get(c, 0))
        )
    else:
        lines.append("- Requested `sound_requests.json`: not provided (audit of existing assets only)")

    lines += [
        "",
        "## Sources cross-referenced",
        "",
        f"- Combat: {len(src['weapon_families'])} weapon families (`combat/families.json`), "
        f"{sum(src['weapon_counts'].values())} weapon/ammo rows (`combat/weapons.json`), "
        f"{len(src['armour_materials'])} armour/flesh hit targets (`combat/gear_materials.json` + flesh), "
        f"{len(src['hit_zones'])} hit zones",
        f"- Magic: {len(src['spell_schools'])} spell schools (`{src['magic_source']}`), "
        f"{len(src['spell_forms'])} forms (`magic/forms.json`), "
        f"{len(src['interactions'])} MatterSim interactions (`magic/interactions.json`)",
        f"- Monsters: {len(src['body_types'])} body types (`monsters/bodies.json` + humanoid)",
        f"- Biomes: {len(src['biome_families'])} biome families across {src['biome_count']} biomes (`biomes/_index.json`)",
        f"- Surfaces: {len(src['surface_cues'])} unique cues across {len(src['surface_sfx'])} surfaces (`{src['surface_source']}`)",
        "",
        "## Coverage summary",
        "",
        "| Domain | Gate | Required | Existing | + Requested | Combined | Uncovered |",
        "|---|---|---:|---:|---:|---:|---:|",
    ]
    summary_rows = [
        ("Weapon family phases (swing/hit/block/parry)", "required", "weapon_phases"),
        ("Armour material hits (incl. flesh & timber)", "required", "armour_materials"),
        ("Spell schools (cast & impact)", "required", "spell_schools"),
        ("MatterSim reactions", "required", "matter_reactions"),
        ("Creature & humanoid body types (hurt/death)", "required", "body_types"),
        ("Biome family ambience beds", "required", "biome_families"),
        ("Short UI cue set", "required", "ui_cues"),
        ("Material surfaces (`material_audio.gd`)", "backlog", "surfaces"),
        ("Spell forms (`magic/forms.json`)", "backlog", "spell_forms"),
    ]
    for label, gate, key in summary_rows:
        g = cov[key]
        lines.append(
            f"| {label} | {gate} | {g['total']} | {g['existing']} | {g['requested_new']} | "
            f"{g['combined']} | {g['uncovered']} |"
        )

    # Detailed domain tables
    lines += [
        "",
        "## Weapon family coverage",
        "",
        "| Family | swing | hit | block | parry |",
        "|---|---|---|---|---|",
    ]
    wpn_lookup = {r["tag"]: r for r in cov["weapon_phases"]["rows"]}
    for fam in src["weapon_families"]:
        cells = []
        for ph in WEAPON_PHASES:
            row = wpn_lookup[f"weapon:{fam}:{ph}"]
            names = row["existing"] + row["requested"]
            if len(names) > 2:
                cell = f"`{names[0]}`, `{names[1]}` (+{len(names) - 2})"
            else:
                cell = _fmt_names(names)
            cells.append(cell)
        lines.append(f"| `{fam}` | " + " | ".join(cells) + " |")

    lines += [
        "",
        "## Spell school coverage",
        "",
        "| School | Rollout | cast | impact |",
        "|---|---|---|---|",
    ]
    sp_lookup = {r["tag"]: r for r in cov["spell_schools"]["rows"]}
    for s in src["spell_schools"]:
        sid = s["id"]
        c_row = sp_lookup[f"spell:{sid}:cast"]
        i_row = sp_lookup[f"spell:{sid}:impact"]
        lines.append(
            f"| `{sid}` (`{s['school']}`) | {s['rollout']} | "
            f"{_fmt_names(c_row['existing'] + c_row['requested'])} | "
            f"{_fmt_names(i_row['existing'] + i_row['requested'])} |"
        )

    lines += [
        "",
        "## Armour material hit coverage",
        "",
        "| Armour material | Existing | Requested |",
        "|---|---|---|",
    ]
    for row in cov["armour_materials"]["rows"]:
        mat = row["tag"].split(":", 1)[1]
        lines.append(f"| `{mat}` | {_fmt_names(row['existing'])} | {_fmt_names(row['requested'])} |")

    lines += [
        "",
        "## MatterSim reaction coverage",
        "",
        "| Reaction | Existing | Requested |",
        "|---|---|---|",
    ]
    for row in cov["matter_reactions"]["rows"]:
        rxn = row["tag"].split(":", 1)[1]
        lines.append(f"| `{rxn}` | {_fmt_names(row['existing'])} | {_fmt_names(row['requested'])} |")

    lines += [
        "",
        "## Creature & humanoid body type coverage",
        "",
        "| Body type | Archetypes | hurt | death |",
        "|---|---:|---|---|",
    ]
    bd_lookup = {r["tag"]: r for r in cov["body_types"]["rows"]}
    for body in src["body_types"]:
        h_row = bd_lookup[f"body:{body}:hurt"]
        d_row = bd_lookup[f"body:{body}:death"]
        arch_n = src["archetypes_by_body"].get(body, 0)
        lines.append(
            f"| `{body}` | {arch_n} | "
            f"{_fmt_names(h_row['existing'] + h_row['requested'])} | "
            f"{_fmt_names(d_row['existing'] + d_row['requested'])} |"
        )

    lines += [
        "",
        "## UI cue coverage",
        "",
        "| UI cue | Existing | Requested |",
        "|---|---|---|",
    ]
    for row in cov["ui_cues"]["rows"]:
        cue = row["tag"].split(":", 1)[1]
        lines.append(f"| `{cue}` | {_fmt_names(row['existing'])} | {_fmt_names(row['requested'])} |")

    lines += [
        "",
        "## Biome family ambience coverage",
        "",
        "| Family | Layer | Biomes | Existing `amb` | Requested `amb` |",
        "|---|---|---:|---|---|",
    ]
    bm_lookup = {r["tag"]: r for r in cov["biome_families"]["rows"]}
    for fam in sorted(src["biome_families"]):
        info = src["biome_families"][fam]
        row = bm_lookup[f"biome:{fam}"]
        lines.append(
            f"| `{fam}` | {', '.join(info['layers'])} | {len(info['biomes'])} | "
            f"{_fmt_names(row['existing'])} | {_fmt_names(row['requested'])} |"
        )

    lines += [
        "",
        "## Material surface cue coverage (`material_audio.gd`)",
        "",
        "| Surface | step | land | hit |",
        "|---|---|---|---|",
    ]
    sf_lookup = {r["tag"]: r for r in cov["surfaces"]["rows"]}
    for surf, acts in src["surface_sfx"].items():
        cells = []
        for act in ("step", "land", "hit"):
            cue = acts.get(act)
            if not cue:
                cells.append("—")
                continue
            row = sf_lookup[f"surface:{cue}"]
            tag_stat = "existing" if row["existing"] else "requested" if row["requested"] else "MISSING"
            cells.append(f"`{cue}` ({tag_stat})")
        lines.append(f"| `{surf}` | " + " | ".join(cells) + " |")

    lines += [""]
    for title, rows in (("Errors", rep.errors), ("Warnings", rep.warnings), ("Info", rep.info)):
        lines += [f"## {title} ({len(rows)})", ""]
        if rows:
            lines += [f"- `{code}` `{item}`: {msg}" for code, item, msg in rows]
        else:
            lines.append("- none")
        lines.append("")

    return "\n".join(lines)


def build_json_payload(src: dict, existing: dict, requests: dict, cov: dict, rep: Report) -> dict:
    return {
        "tool_version": TOOL_VERSION,
        "summary": {
            "errors": len(rep.errors),
            "warnings": len(rep.warnings),
            "info": len(rep.info),
            "existing_sounds": len(existing["entries"]),
            "existing_base_cues": len(existing["base_to_names"]),
            "existing_on_disk": existing["on_disk_count"],
            "extra_sounds": len(existing.get("extra_entries", {})),
            "missing_assets": len(existing["missing_assets"]),
            "orphan_assets": len(existing["orphan_assets"]),
            "requested_sounds": len(requests["entries"]),
            "requested_by_kind": requests["by_kind"],
            "requested_by_category": requests["by_category"],
            "requested_by_priority": {str(k): v for k, v in requests["by_priority"].items()},
        },
        "coverage": {
            k: {mk: mv for mk, mv in v.items() if mk != "rows"}
            for k, v in cov.items()
        },
        "uncovered": {
            k: [r["tag"] for r in v["rows"] if r["status"] == "uncovered"]
            for k, v in cov.items()
        },
        "errors": [list(x) for x in rep.errors],
        "warnings": [list(x) for x in rep.warnings],
        "info": [list(x) for x in rep.info],
    }


def main(argv: list[str] | None = None) -> int:
    ap = argparse.ArgumentParser(
        description=__doc__.split("\n\n")[0],
        formatter_class=argparse.RawDescriptionHelpFormatter,
    )
    ap.add_argument("--data", default="data", help="design data root (default: data)")
    ap.add_argument("--sounds", default="game/audio/sounds.json", help="existing game/audio/sounds.json")
    ap.add_argument("--assets", default="game/audio", help="existing audio assets root (default: game/audio)")
    ap.add_argument("--requests", default=None, help="sound_requests.json manifest to validate & cross-check")
    ap.add_argument("--surfaces", default=None, help="path to material_audio.gd (auto-discovered if omitted)")
    ap.add_argument("--out", default=None, help="write Markdown report to this path")
    ap.add_argument("--json", default=None, help="write machine-readable JSON summary to this path")
    ap.add_argument("--strict", action="store_true", help="exit 1 if any errors are found")
    args = ap.parse_args(argv)

    try:
        src = gather_sources(args.data, args.surfaces)
        sounds_doc = load_json(args.sounds)
        if not isinstance(sounds_doc, dict):
            raise InputError("sounds.json must be a JSON object")
        requests_doc = None
        if args.requests:
            requests_doc = load_json(args.requests)
            if not isinstance(requests_doc, dict):
                raise InputError("sound_requests.json must be a JSON object")
    except InputError as e:
        print(f"audio_audit: {e}", file=sys.stderr)
        return 2

    rep = Report()
    try:
        existing = scan_existing_assets(sounds_doc, args.assets, rep, sibling_manifests(args.sounds))
        requests = validate_requests(requests_doc, existing, src, rep)
    except InputError as e:
        print(f"audio_audit: {e}", file=sys.stderr)
        return 2

    cov = compute_coverage(src, existing, requests, rep)
    md = render_markdown(src, existing, requests, cov, rep, args.strict)

    if args.out:
        out_dir = os.path.dirname(os.path.abspath(args.out))
        if out_dir:
            os.makedirs(out_dir, exist_ok=True)
        with open(args.out, "w", encoding="utf-8", newline="\n") as f:
            f.write(md + "\n")

    if args.json:
        json_dir = os.path.dirname(os.path.abspath(args.json))
        if json_dir:
            os.makedirs(json_dir, exist_ok=True)
        payload = build_json_payload(src, existing, requests, cov, rep)
        with open(args.json, "w", encoding="utf-8", newline="\n") as f:
            json.dump(payload, f, indent=2)
            f.write("\n")

    req_note = f", {len(requests['entries'])} requested" if requests["present"] else ""
    print(
        f"audio_audit: {len(existing['entries'])} existing ({existing['on_disk_count']} on disk)"
        f"{req_note}; {len(rep.errors)} errors, {len(rep.warnings)} warnings, {len(rep.info)} info"
    )
    for code, item, msg in rep.errors[:40]:
        print(f"  {code} {item}: {msg}")
    if len(rep.errors) > 40:
        print(f"  ... {len(rep.errors) - 40} more (see the report)")
    if args.out:
        print(f"report: {args.out}")
    return 1 if (args.strict and rep.errors) else 0


if __name__ == "__main__":
    sys.exit(main())
