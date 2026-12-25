#!/usr/bin/env python3
"""Schema validator and Markdown doc generator for RealmGDX client preferences (OFFLOAD JOB-032).

Validates data/config/client_prefs.json against:
  - structural and typing rules (CP01-CP09);
  - zero key collision with world config data/config/schema.json (CP10);
  - optional cross-check of action_id links against data/input/actions.json (CP11);
  - deterministic documentation freshness for docs/CLIENT_PREFS.md (--check-docs / --write-docs).

Usage:
  python3 -I tools/client_prefs/client_prefs.py --schema data/config/client_prefs.json --check-docs docs/CLIENT_PREFS.md
  python3 -I tools/client_prefs/client_prefs.py --schema data/config/client_prefs.json --write-docs docs/CLIENT_PREFS.md
  python3 -I tools/client_prefs/client_prefs.py --schema data/config/client_prefs.json --world-schema data/config/schema.json --actions data/input/actions.json

Python 3.11+ standard library only.
Exit codes: 0 valid (and docs fresh/written), 1 validation or doc-freshness error, 2 bad inputs/usage.
"""
from __future__ import annotations

import argparse
import difflib
import json
import math
import os
import re
import sys
from dataclasses import dataclass
from typing import Any

TOOL_VERSION = "1.0"
EXPECTED_FORMAT = "realm-client-prefs-schema"
VALID_TYPES = ("bool", "int", "float", "enum")
VALID_SCOPES = ("per_player", "host")
REQUIRED_PREF_KEYS = ("key", "type", "default", "group", "scope", "per_player", "doc")
ALLOWED_PREF_KEYS = frozenset(
    REQUIRED_PREF_KEYS + ("range", "values", "unit", "step", "legacy_key", "action_id")
)
KEY_RE = re.compile(r"^[a-z][a-z0-9_]*\.[a-z][a-z0-9_]*$")
GROUP_ID_RE = re.compile(r"^[a-z][a-z0-9_]*$")

# Accepted toggleable / hold field conventions when reading JOB-031's data/input/actions.json.
_TOGGLE_BOOL_KEYS = ("toggleable", "allow_toggle", "can_toggle", "supports_toggle", "hold_toggleable")
_MODE_KEYS = ("hold_or_toggle", "mode", "input_mode", "activation", "trigger", "kind")
_HOLD_MODES = frozenset({"hold", "hold_or_toggle", "hold_toggleable", "tap_or_hold"})
_EXPLICIT_TOGGLE_MODES = frozenset({"hold_or_toggle", "hold_toggleable"})


class InputError(Exception):
    """Raised when an input file cannot be read or parsed."""


@dataclass(frozen=True)
class Finding:
    rule: str
    subject: str
    message: str

    def format_line(self) -> str:
        return f"ERROR {self.rule} [{self.subject}]: {self.message}"


class _DupDict(dict):
    duplicate_keys: list[str]


def _pairs_hook(pairs: list[tuple[str, Any]]) -> dict[str, Any]:
    seen: dict[str, Any] = {}
    dups: list[str] = []
    for k, v in pairs:
        if k in seen:
            dups.append(k)
        seen[k] = v
    if dups:
        obj = _DupDict(seen)
        obj.duplicate_keys = dups
        return obj
    return seen


def _collect_dup_keys(obj: Any, path: str = "$") -> list[tuple[str, str]]:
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


def load_json(path: str) -> tuple[Any, list[tuple[str, str]]]:
    try:
        with open(path, "rb") as fh:
            raw = fh.read()
    except OSError as exc:
        raise InputError(f"cannot read {path}: {exc}") from exc
    if raw.startswith(b"\xef\xbb\xbf"):
        raise InputError(f"UTF-8 BOM not allowed in {path}")
    try:
        text = raw.decode("utf-8")
        obj = json.loads(text, object_pairs_hook=_pairs_hook)
    except (UnicodeDecodeError, json.JSONDecodeError) as exc:
        raise InputError(f"invalid UTF-8 JSON in {path}: {exc}") from exc
    return obj, _collect_dup_keys(obj)


def _is_strict_int(v: Any) -> bool:
    return isinstance(v, int) and not isinstance(v, bool)


def _is_finite_number(v: Any) -> bool:
    return isinstance(v, (int, float)) and not isinstance(v, bool) and math.isfinite(v)


def _is_nonempty_str(v: Any) -> bool:
    return isinstance(v, str) and bool(v.strip())


# -------------------------------------------------------------------------------------- value checks
def validate_value(pref: dict[str, Any], value: Any) -> tuple[bool, str]:
    """Validate a candidate runtime value against a single validated pref declaration."""
    ptype = pref.get("type")
    if ptype == "bool":
        if isinstance(value, bool):
            return True, ""
        return False, f"expected bool, got {type(value).__name__} ({value!r})"
    if ptype == "int":
        if not _is_strict_int(value):
            return False, f"expected int, got {type(value).__name__} ({value!r})"
        lo, hi = pref["range"]
        if not (lo <= value <= hi):
            return False, f"value {value} outside range [{lo}, {hi}]"
        return True, ""
    if ptype == "float":
        if not _is_finite_number(value):
            return False, f"expected finite number, got {type(value).__name__} ({value!r})"
        lo, hi = pref["range"]
        if not (lo <= value <= hi):
            return False, f"value {value} outside range [{lo}, {hi}]"
        return True, ""
    if ptype == "enum":
        if not isinstance(value, str):
            return False, f"expected string enum value, got {type(value).__name__} ({value!r})"
        if value not in pref["values"]:
            return False, f"value {value!r} not in allowed values {pref['values']!r}"
        return True, ""
    return False, f"unknown pref type {ptype!r}"


def resolve_defaults(schema: dict[str, Any], scope: str | None = None) -> dict[str, Any]:
    """Return {key: default} for all prefs (optionally filtered by scope)."""
    out: dict[str, Any] = {}
    for pref in schema.get("prefs", []):
        if scope is not None and pref.get("scope") != scope:
            continue
        out[pref["key"]] = pref["default"]
    return out


# -------------------------------------------------------------------------------------- world & actions loaders
def load_world_keys(world_schema_path: str) -> set[str]:
    obj, dups = load_json(world_schema_path)
    if dups:
        raise InputError(f"duplicate JSON keys in world schema {world_schema_path}: {dups[0]}")
    if not isinstance(obj, dict) or not isinstance(obj.get("knobs"), list):
        raise InputError(f"world schema {world_schema_path} missing top-level 'knobs' list")
    keys: set[str] = set()
    for knob in obj["knobs"]:
        if isinstance(knob, dict) and isinstance(knob.get("key"), str):
            keys.add(knob["key"])
    aliases = obj.get("requested_aliases")
    if isinstance(aliases, dict):
        keys.update(k for k in aliases if isinstance(k, str))
    return keys


def parse_actions_file(actions_path: str) -> tuple[dict[str, dict[str, Any]], set[str], bool]:
    """Parse data/input/actions.json.

    Returns (all_actions_by_id, toggleable_hold_ids, has_explicit_toggle_markers).
    Supports both list-of-dicts (`actions: [{"id": ...}]`) and dict (`actions: {"sprint": {...}}`).
    """
    obj, dups = load_json(actions_path)
    if dups:
        raise InputError(f"duplicate JSON keys in actions file {actions_path}: {dups[0]}")
    if not isinstance(obj, dict) or "actions" not in obj:
        raise InputError(f"actions file {actions_path} missing top-level 'actions'")

    raw = obj["actions"]
    actions: dict[str, dict[str, Any]] = {}
    if isinstance(raw, list):
        for i, item in enumerate(raw):
            if not isinstance(item, dict):
                raise InputError(f"actions[{i}] in {actions_path} is not an object")
            aid = item.get("id") or item.get("name") or item.get("action")
            if not _is_nonempty_str(aid):
                raise InputError(f"actions[{i}] in {actions_path} missing string id")
            actions[aid] = item
    elif isinstance(raw, dict):
        for aid, item in raw.items():
            if not isinstance(item, dict):
                raise InputError(f"actions.{aid} in {actions_path} is not an object")
            actions[aid] = item
    else:
        raise InputError(f"'actions' in {actions_path} must be a list or object")

    has_explicit_markers = False
    for entry in actions.values():
        if any(k in entry for k in _TOGGLE_BOOL_KEYS):
            has_explicit_markers = True
            break
        for mk in _MODE_KEYS:
            val = entry.get(mk)
            if isinstance(val, str) and val.lower() in _EXPLICIT_TOGGLE_MODES:
                has_explicit_markers = True
                break
        if has_explicit_markers:
            break

    toggleable_hold: set[str] = set()
    for aid, entry in actions.items():
        is_hold = entry.get("hold") is True
        mode_val: str | None = None
        for mk in _MODE_KEYS:
            if isinstance(entry.get(mk), str):
                mode_val = entry[mk].strip().lower()
                if mode_val in _HOLD_MODES:
                    is_hold = True
                break

        explicit_flag: bool | None = None
        for tk in _TOGGLE_BOOL_KEYS:
            if tk in entry and isinstance(entry[tk], bool):
                explicit_flag = entry[tk]
                break

        if explicit_flag is True:
            # Explicit toggleable marker: must be a hold-capable action (or mode omitted).
            if mode_val is None or is_hold:
                toggleable_hold.add(aid)
        elif explicit_flag is False:
            continue
        elif mode_val in _EXPLICIT_TOGGLE_MODES:
            toggleable_hold.add(aid)
        elif not has_explicit_markers and is_hold:
            toggleable_hold.add(aid)

    return actions, toggleable_hold, has_explicit_markers


# -------------------------------------------------------------------------------------- validation
def validate_schema(
    schema: Any,
    dup_keys: list[tuple[str, str]] | None = None,
    world_keys: set[str] | None = None,
    actions_info: tuple[dict[str, dict[str, Any]], set[str], bool] | None = None,
) -> list[Finding]:
    """Validate a parsed client_prefs schema object and return all findings."""
    findings: list[Finding] = []

    def err(rule: str, subject: str, message: str) -> None:
        findings.append(Finding(rule, subject, message))

    for path, key in dup_keys or []:
        err("CP01", path, f"duplicate JSON key {key!r} inside {path}")

    if not isinstance(schema, dict):
        err("CP01", "$", "schema root must be a JSON object")
        return findings

    if schema.get("format") != EXPECTED_FORMAT:
        err("CP01", "$.format", f"expected format {EXPECTED_FORMAT!r}, got {schema.get('format')!r}")
    sv = schema.get("schema_version")
    if not _is_strict_int(sv) or sv < 1:
        err("CP01", "$.schema_version", f"schema_version must be an integer >= 1, got {sv!r}")
    if not _is_nonempty_str(schema.get("doc")):
        err("CP01", "$.doc", "top-level doc must be a non-empty string")
    if "types" in schema and not isinstance(schema["types"], dict):
        err("CP01", "$.types", "top-level types must be an object")
    if "scopes" in schema and not isinstance(schema["scopes"], dict):
        err("CP01", "$.scopes", "top-level scopes must be an object")

    groups_raw = schema.get("groups")
    declared_groups: dict[str, dict[str, Any]] = {}
    if not isinstance(groups_raw, list) or not groups_raw:
        err("CP01", "$.groups", "groups must be a non-empty list of group declarations")
    else:
        for i, g in enumerate(groups_raw):
            sub = f"$.groups[{i}]"
            if not isinstance(g, dict):
                err("CP01", sub, "group entry must be an object")
                continue
            gid = g.get("id")
            if not isinstance(gid, str) or not GROUP_ID_RE.match(gid):
                err("CP01", sub, f"group id {gid!r} must match {GROUP_ID_RE.pattern}")
                continue
            if gid in declared_groups:
                err("CP01", sub, f"duplicate group id {gid!r}")
                continue
            if not _is_nonempty_str(g.get("label")):
                err("CP01", f"group:{gid}", "group missing non-empty 'label'")
            if not _is_nonempty_str(g.get("doc")):
                err("CP01", f"group:{gid}", "group missing non-empty 'doc'")
            declared_groups[gid] = g

    prefs_raw = schema.get("prefs")
    if not isinstance(prefs_raw, list) or not prefs_raw:
        err("CP01", "$.prefs", "prefs must be a non-empty list")
        return findings

    seen_keys: set[str] = set()
    seen_legacy: dict[str, str] = {}
    seen_actions: dict[str, str] = {}
    used_groups: set[str] = set()

    for i, pref in enumerate(prefs_raw):
        fallback_sub = f"$.prefs[{i}]"
        if not isinstance(pref, dict):
            err("CP02", fallback_sub, "pref entry must be an object")
            continue

        raw_key = pref.get("key")
        sub = raw_key if isinstance(raw_key, str) and raw_key else fallback_sub

        for req in REQUIRED_PREF_KEYS:
            if req not in pref:
                err("CP02", sub, f"missing required field {req!r}")

        unknown = sorted(set(pref.keys()) - ALLOWED_PREF_KEYS)
        if unknown:
            err("CP02", sub, f"unknown field(s) {unknown!r}")

        if not isinstance(raw_key, str) or not KEY_RE.match(raw_key):
            err("CP02", sub, f"key {raw_key!r} must be dotted lowercase 'namespace.name'")
        else:
            if raw_key in seen_keys:
                err("CP03", raw_key, f"duplicate pref key {raw_key!r}")
            seen_keys.add(raw_key)
            if world_keys is not None and raw_key in world_keys:
                err(
                    "CP10",
                    raw_key,
                    f"pref key {raw_key!r} collides with world schema.json knob or alias",
                )

        if "doc" in pref and not _is_nonempty_str(pref.get("doc")):
            err("CP02", sub, "doc must be a non-empty string")

        grp = pref.get("group")
        if grp is not None:
            if not isinstance(grp, str) or grp not in declared_groups:
                err("CP04", sub, f"group {grp!r} is not declared in top-level groups")
            else:
                used_groups.add(grp)

        scope = pref.get("scope")
        per_player = pref.get("per_player")
        if scope not in VALID_SCOPES:
            err("CP05", sub, f"scope {scope!r} must be one of {list(VALID_SCOPES)}")
        if not isinstance(per_player, bool):
            err("CP05", sub, f"per_player must be boolean, got {type(per_player).__name__}")
        elif scope in VALID_SCOPES and per_player != (scope == "per_player"):
            err(
                "CP05",
                sub,
                f"per_player={per_player} disagrees with scope={scope!r} "
                f"(expected per_player={scope == 'per_player'})",
            )

        ptype = pref.get("type")
        if ptype not in VALID_TYPES:
            err("CP06", sub, f"type {ptype!r} must be one of {list(VALID_TYPES)}")
        else:
            type_shape_ok = True
            if ptype == "bool":
                for forbidden in ("range", "values", "step"):
                    if forbidden in pref:
                        err("CP07", sub, f"bool pref must not declare {forbidden!r}")
                        type_shape_ok = False
            elif ptype in ("int", "float"):
                if "values" in pref:
                    err("CP07", sub, f"{ptype} pref must not declare 'values'")
                    type_shape_ok = False
                rng = pref.get("range")
                num_check = _is_strict_int if ptype == "int" else _is_finite_number
                if not (
                    isinstance(rng, list)
                    and len(rng) == 2
                    and num_check(rng[0])
                    and num_check(rng[1])
                    and rng[0] < rng[1]
                ):
                    err("CP07", sub, f"{ptype} pref requires range [min, max] with min < max, got {rng!r}")
                    type_shape_ok = False
                if "step" in pref:
                    step = pref["step"]
                    if not num_check(step) or step <= 0:
                        err("CP07", sub, f"{ptype} step must be a positive {ptype}, got {step!r}")
                    elif type_shape_ok and step > (rng[1] - rng[0]):
                        err("CP07", sub, f"step {step} exceeds range span {rng[1] - rng[0]}")
            elif ptype == "enum":
                for forbidden in ("range", "step"):
                    if forbidden in pref:
                        err("CP07", sub, f"enum pref must not declare {forbidden!r}")
                        type_shape_ok = False
                vals = pref.get("values")
                if not (
                    isinstance(vals, list)
                    and len(vals) >= 2
                    and all(_is_nonempty_str(v) for v in vals)
                    and len(set(vals)) == len(vals)
                ):
                    err(
                        "CP07",
                        sub,
                        f"enum pref requires 'values' list of >= 2 unique non-empty strings, got {vals!r}",
                    )
                    type_shape_ok = False

            if type_shape_ok and "default" in pref:
                ok, reason = validate_value(pref, pref["default"])
                if not ok:
                    err("CP08", sub, f"invalid default: {reason}")

        for opt_str in ("unit", "legacy_key", "action_id"):
            if opt_str in pref and not _is_nonempty_str(pref[opt_str]):
                err("CP09", sub, f"{opt_str} must be a non-empty string")

        if _is_nonempty_str(pref.get("legacy_key")):
            lk = pref["legacy_key"]
            if lk in seen_legacy:
                err("CP03", sub, f"duplicate legacy_key {lk!r} (already mapped by {seen_legacy[lk]})")
            else:
                seen_legacy[lk] = sub

        if _is_nonempty_str(pref.get("action_id")):
            aid = pref["action_id"]
            if aid in seen_actions:
                err("CP03", sub, f"duplicate action_id {aid!r} (already mapped by {seen_actions[aid]})")
            else:
                seen_actions[aid] = sub
            if scope != "per_player":
                err("CP09", sub, f"action_id pref must have scope 'per_player', got {scope!r}")
            valid_toggle_type = ptype == "bool" or (
                ptype == "enum"
                and isinstance(pref.get("values"), list)
                and set(pref["values"]) == {"hold", "toggle"}
            )
            if not valid_toggle_type:
                err(
                    "CP09",
                    sub,
                    "action_id hold-vs-toggle pref must be type 'bool' or enum ['hold', 'toggle']",
                )

    for gid in declared_groups:
        if gid not in used_groups:
            err("CP04", f"group:{gid}", f"declared group {gid!r} has no prefs")

    if actions_info is not None:
        all_actions, toggleable_hold, has_explicit_markers = actions_info
        for aid, pref_key in sorted(seen_actions.items()):
            if aid not in all_actions:
                err("CP11", pref_key, f"action_id {aid!r} not found in actions.json")
            elif aid not in toggleable_hold:
                err(
                    "CP11",
                    pref_key,
                    f"action_id {aid!r} exists in actions.json but is not a toggleable hold action",
                )
        if has_explicit_markers:
            for aid in sorted(toggleable_hold - set(seen_actions)):
                err(
                    "CP11",
                    f"action:{aid}",
                    f"toggleable hold action {aid!r} in actions.json has no hold-vs-toggle pref",
                )

    return findings


# -------------------------------------------------------------------------------------- doc generation
def _format_num(v: Any) -> str:
    if isinstance(v, float):
        return f"{v:g}" if v != int(v) else f"{v:.1f}"
    return str(v)


def _format_range_or_values(pref: dict[str, Any]) -> str:
    ptype = pref["type"]
    if ptype == "bool":
        return "`true` / `false`"
    if ptype == "enum":
        return " \\| ".join(f"`{v}`" for v in pref["values"])
    lo, hi = pref["range"]
    out = f"`{_format_num(lo)}`..`{_format_num(hi)}`"
    if "unit" in pref:
        out += f" ({pref['unit']})"
    return out


def _format_details(pref: dict[str, Any]) -> str:
    parts: list[str] = []
    if "step" in pref:
        parts.append(f"step `{_format_num(pref['step'])}`")
    if "legacy_key" in pref:
        parts.append(f"legacy `{pref['legacy_key']}`")
    if "action_id" in pref:
        parts.append(f"action `{pref['action_id']}`")
    return ", ".join(parts) if parts else "-"


def _esc_md(text: str) -> str:
    return text.replace("|", "\\|").replace("\n", " ").strip()


def render_docs(schema: dict[str, Any]) -> str:
    """Render deterministic Markdown documentation for docs/CLIENT_PREFS.md."""
    prefs: list[dict[str, Any]] = schema["prefs"]
    groups: list[dict[str, Any]] = schema["groups"]
    per_player_prefs = [p for p in prefs if p["scope"] == "per_player"]
    host_prefs = [p for p in prefs if p["scope"] == "host"]
    legacy_prefs = [p for p in prefs if "legacy_key" in p]
    action_prefs = [p for p in prefs if "action_id" in p]
    storage = schema.get("storage") or {}
    pp_path = storage.get("per_player", "user://prefs_<slot>.cfg")
    host_path = storage.get("host", "user://host_prefs.cfg")
    legacy_path = storage.get("legacy_per_player", "user://m2_prefs_<slot>.cfg")

    lines: list[str] = [
        "# RealmGDX Client Preferences & Host Save Settings",
        "",
        f"*Generated from `data/config/client_prefs.json` (`schema_version` {schema['schema_version']}) by "
        "`tools/client_prefs/client_prefs.py`. Do not edit this file by hand — edit "
        "`data/config/client_prefs.json` and run `--write-docs docs/CLIENT_PREFS.md`.*",
        "",
        schema["doc"],
        "",
        "---",
        "",
        "## 1. Scope & World-Config Boundary (`MULTIPLAYER_READY` rule 10)",
        "",
        "Client preferences and host save-policy settings are intentionally separated from "
        "`data/config/schema.json` (deterministic world knobs):",
        "",
        "- **Zero key collisions:** Every key in `data/config/client_prefs.json` is validated against "
        "`data/config/schema.json` (`knobs[]` and `requested_aliases`) by rule `CP10`.",
        "- **Outside Chronicle `KNOB` & world hash:** Changing any key here never alters deterministic "
        "simulation state, world generation, or save state hashes.",
        "- **Explicit `per_player` parity:** Every entry declares both `scope` (`per_player` or `host`) and "
        "boolean `per_player` (`per_player == (scope == \"per_player\")`, enforced by `CP05`).",
        "",
        "| Scope | `per_player` | Count | Storage | Owner & Multiplayer Rule |",
        "|---|---|---|---|---|",
        f"| `per_player` | `true` | {len(per_player_prefs)} | `{pp_path}` | "
        "Local to each player slot; never broadcast as world config (`docs/MULTIPLAYER_READY.md` rule 10). |",
        f"| `host` | `false` | {len(host_prefs)} | `{host_path}` | "
        "Session-host policy (`docs/SAVES.md` §3 & §6 Q8). Single-player is its own host; in multiplayer only the host reads and applies it. |",
        "",
        f"**Totals:** {len(prefs)} preferences across {len(groups)} groups "
        f"({len(per_player_prefs)} `per_player`, {len(host_prefs)} `host`; "
        f"{len(legacy_prefs)} mapped from legacy `player_prefs.gd`, "
        f"{len(action_prefs)} linked to `JOB-031` hold actions).",
        "",
        "---",
        "",
        "## 2. Preference Reference",
        "",
    ]

    for g in groups:
        gprefs = [p for p in prefs if p["group"] == g["id"]]
        if not gprefs:
            continue
        lines.extend([
            f"### {g['label']} (`{g['id']}`)",
            "",
            g["doc"],
            "",
            "| Key | Type | Range / Values | Default | Scope | `per_player` | Details | Description |",
            "|---|---|---|---|---|---|---|---|",
        ])
        for p in gprefs:
            default_txt = f"`{json.dumps(p['default'])}`"
            pp_txt = "`true`" if p["per_player"] else "`false`"
            lines.append(
                f"| `{p['key']}` | `{p['type']}` | {_format_range_or_values(p)} | {default_txt} | "
                f"`{p['scope']}` | {pp_txt} | {_format_details(p)} | {_esc_md(p['doc'])} |"
            )
        lines.append("")

    lines.extend([
        "---",
        "",
        "## 3. Legacy `player_prefs.gd` Key Mapping",
        "",
        f"`game/scenes/inn/player_prefs.gd` currently persists four per-player settings in `{legacy_path}` "
        "(renamed to `" + pp_path + "` per `docs/SAVES.md` §4). Because `data/config/schema.json` already "
        "declares world-default knobs `combat.style`, `content.gore`, and `camera.default`, this schema "
        "assigns collision-free client keys while preserving exact defaults, enums, and clamps:",
        "",
        "| Client Pref Key | Legacy `ConfigFile` Key | Default | Valid Range / Values | Notes |",
        "|---|---|---|---|---|",
    ])
    legacy_notes = {
        "combat.style": "Avoids colliding with world knob `combat.style` in `data/config/schema.json`; matches `STYLES` in `player_prefs.gd`.",
        "camera": "Avoids colliding with world knob `camera.default` in `data/config/schema.json`; matches `CAMERAS` in `player_prefs.gd`.",
        "content.gore": "Avoids colliding with world knob `content.gore` in `data/config/schema.json`; matches `GORE` in `player_prefs.gd`.",
        "mouse_sensitivity": "Matches `player_prefs.gd` default `1.0` and clamp `[0.2, 4.0]` (`pause_menu.gd` slider uses step `0.05` and currently caps at `3.0`).",
    }
    for p in legacy_prefs:
        lk = p["legacy_key"]
        note = legacy_notes.get(lk, "Migrated from `player_prefs.gd`.")
        lines.append(
            f"| `{p['key']}` | `{lk}` | `{json.dumps(p['default'])}` | "
            f"{_format_range_or_values(p)} | {note} |"
        )
    lines.append("")

    lines.extend([
        "---",
        "",
        "## 4. Hold-vs-Toggle Action Links (`JOB-031`)",
        "",
        "Every toggleable hold action declared by `JOB-031` (`data/input/actions.json`) has a dedicated "
        "per-player preference carrying an explicit `action_id` reference (`false` = hold, `true` = toggle; "
        "`docs/GAPS.md` G-33):",
        "",
        "| Client Pref Key | `action_id` | Type | Default | Meaning |",
        "|---|---|---|---|---|",
    ])
    for p in action_prefs:
        lines.append(
            f"| `{p['key']}` | `{p['action_id']}` | `{p['type']}` | "
            f"`{json.dumps(p['default'])}` | {_esc_md(p['doc'])} |"
        )
    lines.extend([
        "",
        "Pass `--actions data/input/actions.json` (auto-detected when present) to verify `CP11`: every "
        "`action_id` resolves to a toggleable hold action in `actions.json` and every toggleable hold action "
        "has a matching preference.",
        "",
        "---",
        "",
        "## 5. Validation Rules & CLI",
        "",
        "```bash",
        "PYTHONDONTWRITEBYTECODE=1 python3 -m pytest -q -p no:cacheprovider tools/client_prefs/tests",
        "python3 -I tools/client_prefs/client_prefs.py --schema data/config/client_prefs.json --check-docs docs/CLIENT_PREFS.md",
        "```",
        "",
        "| Option | Meaning |",
        "|---|---|",
        "| `--schema PATH` | Client prefs schema JSON (default `data/config/client_prefs.json`). |",
        "| `--world-schema PATH` | World config `schema.json` for collision checks (auto-detected next to `--schema` when present). |",
        "| `--actions PATH` | Optional `data/input/actions.json` for `action_id` cross-checking (auto-detected at `../input/actions.json` when present). |",
        "| `--check-docs PATH` | Verify `PATH` matches the generated Markdown verbatim (exits 1 if missing or stale). |",
        "| `--write-docs PATH` | Regenerate `PATH` from `--schema` when validation passes. |",
        "| `--json PATH` | Write machine-readable validation summary JSON. |",
        "",
        "**Rules:**",
        "",
        "- `CP01` top-level structure (`format`, `schema_version`, `doc`, unique `groups`, non-empty `prefs`, no duplicate JSON keys).",
        "- `CP02` required fields per pref (`key`, `type`, `default`, `group`, `scope`, `per_player`, `doc`), dotted `namespace.name` key format, no unknown fields.",
        "- `CP03` unique `key`, `legacy_key`, and `action_id` across all prefs.",
        "- `CP04` every pref `group` is declared in `groups[]` and every declared group contains at least one pref.",
        "- `CP05` valid `scope` (`per_player` or `host`) and strict `per_player == (scope == \"per_player\")` parity.",
        "- `CP06` valid `type` (`bool`, `int`, `float`, `enum`).",
        "- `CP07` type-appropriate bounds (`range: [min, max]` with `min < max` for `int`/`float`; `values` with ≥ 2 unique strings for `enum`; optional positive `step` within span; forbidden mismatched keywords).",
        "- `CP08` `default` matches `type` and falls inside `range` or `values`.",
        "- `CP09` optional metadata (`unit`, `legacy_key`, `action_id`) non-empty; `action_id` prefs are `per_player` and `bool` or `enum(['hold', 'toggle'])`.",
        "- `CP10` zero key collision against world `data/config/schema.json` (`knobs[].key` and `requested_aliases`).",
        "- `CP11` when `data/input/actions.json` is available, every `action_id` exists as a toggleable hold action and every explicitly toggleable hold action is covered.",
        "",
        "---",
        "",
        "## 6. CI Integration (`tools/ci/data_tools_ci.sh`)",
        "",
        "Add these two gates to `tools/ci/data_tools_ci.sh` (not modified by `JOB-032`):",
        "",
        "```bash",
        'gate "client_prefs tests"                                         pytest_suite tools/client_prefs/tests',
        'gate "client_prefs schema & doc check"                            $PY -I -B tools/client_prefs/client_prefs.py --schema data/config/client_prefs.json --check-docs docs/CLIENT_PREFS.md',
        "```",
        "",
    ])
    return "\n".join(lines)


# -------------------------------------------------------------------------------------- CLI
def _detect_world_schema(schema_path: str, explicit: str | None) -> str | None:
    if explicit is not None:
        return explicit
    candidate = os.path.join(os.path.dirname(os.path.abspath(schema_path)), "schema.json")
    return candidate if os.path.isfile(candidate) else None


def _detect_actions_file(schema_path: str, explicit: str | None) -> str | None:
    if explicit is not None:
        return explicit
    data_dir = os.path.dirname(os.path.dirname(os.path.abspath(schema_path)))
    candidate = os.path.join(data_dir, "input", "actions.json")
    return candidate if os.path.isfile(candidate) else None


def main(argv: list[str] | None = None) -> int:
    ap = argparse.ArgumentParser(
        description="Validate RealmGDX client preferences schema and check/generate docs/CLIENT_PREFS.md."
    )
    ap.add_argument(
        "--schema",
        default="data/config/client_prefs.json",
        help="Path to client_prefs.json schema (default: data/config/client_prefs.json).",
    )
    ap.add_argument(
        "--world-schema",
        default=None,
        help="Path to world config schema.json for collision check (default: sibling schema.json if present).",
    )
    ap.add_argument(
        "--actions",
        default=None,
        help="Optional path to data/input/actions.json to cross-check action_id links.",
    )
    ap.add_argument(
        "--check-docs",
        metavar="PATH",
        help="Verify PATH matches generated Markdown docs verbatim.",
    )
    ap.add_argument(
        "--write-docs",
        metavar="PATH",
        help="Write generated Markdown docs to PATH if schema validation passes.",
    )
    ap.add_argument(
        "--json",
        metavar="PATH",
        help="Optional path to write a JSON validation summary.",
    )
    ap.add_argument("--quiet", action="store_true", help="Suppress summary output on success.")
    args = ap.parse_args(argv)

    if args.check_docs and args.write_docs:
        print("client_prefs: use only one of --check-docs or --write-docs", file=sys.stderr)
        return 2

    try:
        schema, dup_keys = load_json(args.schema)
        world_path = _detect_world_schema(args.schema, args.world_schema)
        world_keys = load_world_keys(world_path) if world_path is not None else None
        actions_path = _detect_actions_file(args.schema, args.actions)
        actions_info = parse_actions_file(actions_path) if actions_path is not None else None
    except InputError as exc:
        print(f"client_prefs: {exc}", file=sys.stderr)
        return 2

    findings = validate_schema(
        schema,
        dup_keys=dup_keys,
        world_keys=world_keys,
        actions_info=actions_info,
    )

    prefs = schema.get("prefs", []) if isinstance(schema, dict) and isinstance(schema.get("prefs"), list) else []
    per_player_n = sum(1 for p in prefs if isinstance(p, dict) and p.get("scope") == "per_player")
    host_n = sum(1 for p in prefs if isinstance(p, dict) and p.get("scope") == "host")

    doc_status = "skipped"
    doc_error: str | None = None
    if not findings and (args.write_docs or args.check_docs):
        rendered = render_docs(schema)
        if args.write_docs:
            out_dir = os.path.dirname(os.path.abspath(args.write_docs))
            if out_dir:
                os.makedirs(out_dir, exist_ok=True)
            with open(args.write_docs, "w", encoding="utf-8", newline="\n") as fh:
                fh.write(rendered)
            doc_status = "written"
        elif args.check_docs:
            if not os.path.isfile(args.check_docs):
                doc_status = "missing"
                doc_error = f"docs file not found: {args.check_docs} (run --write-docs {args.check_docs})"
            else:
                try:
                    with open(args.check_docs, "rb") as fh:
                        raw_doc = fh.read()
                    if raw_doc.startswith(b"\xef\xbb\xbf"):
                        doc_status = "stale"
                        doc_error = f"{args.check_docs} has UTF-8 BOM (run --write-docs {args.check_docs})"
                    else:
                        existing = raw_doc.decode("utf-8")
                        if existing != rendered:
                            doc_status = "stale"
                            diff_lines = list(
                                difflib.unified_diff(
                                    existing.splitlines(keepends=True),
                                    rendered.splitlines(keepends=True),
                                    fromfile=args.check_docs,
                                    tofile="generated",
                                    n=2,
                                )
                            )[:24]
                            preview = "".join(diff_lines)
                            doc_error = (
                                f"{args.check_docs} is out of date "
                                f"(run --write-docs {args.check_docs})\n{preview}"
                            )
                        else:
                            doc_status = "up_to_date"
                except (OSError, UnicodeDecodeError) as exc:
                    print(f"client_prefs: cannot read docs {args.check_docs}: {exc}", file=sys.stderr)
                    return 2

    if args.json:
        summary = {
            "tool_version": TOOL_VERSION,
            "schema": args.schema,
            "world_schema": world_path,
            "actions": actions_path,
            "pref_count": len(prefs),
            "per_player_count": per_player_n,
            "host_count": host_n,
            "doc_status": doc_status,
            "errors": [
                {"rule": f.rule, "subject": f.subject, "message": f.message} for f in findings
            ],
        }
        with open(args.json, "w", encoding="utf-8", newline="\n") as fh:
            json.dump(summary, fh, indent=2)
            fh.write("\n")

    for f in findings:
        print(f.format_line())
    if doc_error:
        print(f"ERROR DOCS: {doc_error}")

    ok = not findings and doc_error is None
    if not args.quiet or not ok:
        world_note = f", world-schema checked ({len(world_keys)} keys)" if world_keys is not None else ""
        actions_note = f", actions checked ({len(actions_info[0])} actions)" if actions_info is not None else ""
        docs_note = f", docs {doc_status}" if doc_status != "skipped" else ""
        print(
            f"client_prefs: {len(prefs)} prefs ({per_player_n} per_player, {host_n} host)"
            f"{world_note}{actions_note}{docs_note}; {len(findings) + (1 if doc_error else 0)} errors"
        )
    return 0 if ok else 1


if __name__ == "__main__":
    sys.exit(main())
