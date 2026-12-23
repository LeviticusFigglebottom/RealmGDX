#!/usr/bin/env python3
"""Input action schema validator and GDScript raw-key linter (OFFLOAD JOB-031, docs/INPUT.md).

Validates data/input/actions.json against the RealmGDX input-action schema and scans GDScript
directories for raw KEY_* / MOUSE_BUTTON_* checks outside the designated input layer.

Usage:
  python3 -I tools/input_lint/input_lint.py \\
      --data data/input/actions.json \\
      --scan game spikes/hamlet \\
      --out /tmp/input.md [--json /tmp/input.json] [--strict-raw]

Schema error codes (always exit 1):
  E01  invalid top-level structure (format, version, contexts, groups, actions)
  E02  missing or wrong-type required field on an action
  E03  duplicate action id
  E04  invalid group or context (or duplicate context entry)
  E05  invalid mode or allow_toggle=true on a non-hold action
  E06  invalid or duplicate default_keys token (must be valid Godot 4 KEY_* / MOUSE_BUTTON_*, or a chord
       of held modifiers and one key: "KEY_CTRL+KEY_F1")
  E07  invalid gamepad token (must be null or valid Godot 4 JOY_BUTTON_* / JOY_AXIS_*)
  E08  two actions in the same context share a default_keys token
  E09  two actions in the same context share a non-null gamepad token
  E10  a hold-mode action sits on a pad button that is a layer modifier in a shared context (a layer modifier's
       own action fires on a tap, so it cannot be held; docs/CONTROLS.md "Layers")
  E11  a non-debug action has no route on a standard pad: no gamepad token on a standard button/axis (a chord of
       standard ones counts), and no "pad_route" whose actions all have one (paddles, touchpad, Share and Guide
       are not on every pad)
  E12  invalid "pad_route" (must be a non-empty list of other action ids)
  Gamepad tokens may be a layered chord "<JOY_BUTTON_* modifier>+<JOY_BUTTON_*/JOY_AXIS_* base>"
  ("JOY_BUTTON_LEFT_SHOULDER+JOY_BUTTON_X" = hold LB, press X).

Raw-key scan:
  Scans *.gd under --scan paths, skipping tests/, .godot/, bin/, results/, .git/, __pycache__/
  and designated input-layer files (player_controller.gd, input_map.gd, input_actions.gd,
  input_bindings.gd, keybinds.gd by default). Ignores comments and string literals while
  preserving exact line numbers. Reports raw-key call sites without failing unless --strict-raw.

Exit codes:
  0  actions.json valid (and, if --strict-raw, zero raw-key call sites outside the input layer)
  1  actions.json has schema errors, or --strict-raw found raw-key call sites
  2  inputs could not be loaded (missing/malformed JSON or missing --scan path)

Read-only. Python 3.11+ standard library only.
"""
from __future__ import annotations

import argparse
import json
import os
import re
import sys
from collections import Counter, defaultdict
from dataclasses import asdict, dataclass
from typing import Any

TOOL_VERSION = "1.0"

REQUIRED_CONTEXTS = ("world", "dialogue", "menu", "debug")
VALID_MODES = ("press", "hold", "toggle")
REQUIRED_ACTION_FIELDS = (
    "id",
    "label",
    "group",
    "context",
    "default_keys",
    "gamepad",
    "mode",
    "allow_toggle",
    "remappable",
    "doc",
)

ACTION_ID_RE = re.compile(r"^[a-z][a-z0-9_]*$")
RAW_TOKEN_RE = re.compile(r"\b(KEY_[A-Z0-9_]+|MOUSE_BUTTON_[A-Z0-9_]+)\b")
FUNC_DEF_RE = re.compile(r"^\s*(?:static\s+)?func\s+([A-Za-z_][A-Za-z0-9_]*)\s*\(")

SKIP_DIRS = frozenset({"tests", ".godot", "bin", "results", ".git", "__pycache__"})
DEFAULT_INPUT_LAYER = frozenset({
    "player_controller.gd",
    "input_map.gd",
    "input_actions.gd",
    "input_bindings.gd",
    "keybinds.gd",
})

# Standard Godot 4 @GlobalScope.Key tokens (excluding KEY_NONE / KEY_SPECIAL / KEY_UNKNOWN).
VALID_KEYS: frozenset[str] = frozenset(
    {f"KEY_{chr(c)}" for c in range(ord("A"), ord("Z") + 1)}
    | {f"KEY_{d}" for d in range(10)}
    | {f"KEY_F{n}" for n in range(1, 36)}
    | {f"KEY_KP_{d}" for d in range(10)}
    | {
        "KEY_ESCAPE",
        "KEY_TAB",
        "KEY_BACKTAB",
        "KEY_BACKSPACE",
        "KEY_ENTER",
        "KEY_KP_ENTER",
        "KEY_INSERT",
        "KEY_DELETE",
        "KEY_PAUSE",
        "KEY_PRINT",
        "KEY_SYSREQ",
        "KEY_CLEAR",
        "KEY_HOME",
        "KEY_END",
        "KEY_LEFT",
        "KEY_UP",
        "KEY_RIGHT",
        "KEY_DOWN",
        "KEY_PAGEUP",
        "KEY_PAGEDOWN",
        "KEY_SHIFT",
        "KEY_CTRL",
        "KEY_META",
        "KEY_ALT",
        "KEY_CAPSLOCK",
        "KEY_NUMLOCK",
        "KEY_SCROLLLOCK",
        "KEY_KP_MULTIPLY",
        "KEY_KP_DIVIDE",
        "KEY_KP_SUBTRACT",
        "KEY_KP_PERIOD",
        "KEY_KP_ADD",
        "KEY_MENU",
        "KEY_HYPER",
        "KEY_HELP",
        "KEY_BACK",
        "KEY_FORWARD",
        "KEY_STOP",
        "KEY_REFRESH",
        "KEY_VOLUMEDOWN",
        "KEY_VOLUMEMUTE",
        "KEY_VOLUMEUP",
        "KEY_MEDIAPLAY",
        "KEY_MEDIASTOP",
        "KEY_MEDIAPREVIOUS",
        "KEY_MEDIANEXT",
        "KEY_MEDIARECORD",
        "KEY_HOMEPAGE",
        "KEY_FAVORITES",
        "KEY_SEARCH",
        "KEY_STANDBY",
        "KEY_OPENURL",
        "KEY_LAUNCHMAIL",
        "KEY_LAUNCHMEDIA",
        "KEY_SPACE",
        "KEY_EXCLAM",
        "KEY_QUOTEDBL",
        "KEY_NUMBERSIGN",
        "KEY_DOLLAR",
        "KEY_PERCENT",
        "KEY_AMPERSAND",
        "KEY_APOSTROPHE",
        "KEY_PARENLEFT",
        "KEY_PARENRIGHT",
        "KEY_ASTERISK",
        "KEY_PLUS",
        "KEY_COMMA",
        "KEY_MINUS",
        "KEY_PERIOD",
        "KEY_SLASH",
        "KEY_COLON",
        "KEY_SEMICOLON",
        "KEY_LESS",
        "KEY_EQUAL",
        "KEY_GREATER",
        "KEY_QUESTION",
        "KEY_AT",
        "KEY_BRACKETLEFT",
        "KEY_BACKSLASH",
        "KEY_BRACKETRIGHT",
        "KEY_ASCIICIRCUM",
        "KEY_UNDERSCORE",
        "KEY_QUOTELEFT",
        "KEY_BRACELEFT",
        "KEY_BAR",
        "KEY_BRACERIGHT",
        "KEY_ASCIITILDE",
        "KEY_YEN",
        "KEY_SECTION",
    }
)

VALID_MOUSE_BUTTONS: frozenset[str] = frozenset({
    "MOUSE_BUTTON_LEFT",
    "MOUSE_BUTTON_RIGHT",
    "MOUSE_BUTTON_MIDDLE",
    "MOUSE_BUTTON_WHEEL_UP",
    "MOUSE_BUTTON_WHEEL_DOWN",
    "MOUSE_BUTTON_WHEEL_LEFT",
    "MOUSE_BUTTON_WHEEL_RIGHT",
    "MOUSE_BUTTON_XBUTTON1",
    "MOUSE_BUTTON_XBUTTON2",
})

VALID_KEY_TOKENS: frozenset[str] = VALID_KEYS | VALID_MOUSE_BUTTONS
# A chord: one or more held modifiers, then one key, joined by "+" ("KEY_CTRL+KEY_F1"). Loaded by
# InputBinder.key_token_to_event (modifier flags on the InputEventKey). Used for developer shortcuts.
CHORD_MODIFIERS: frozenset[str] = frozenset({"KEY_CTRL", "KEY_SHIFT", "KEY_ALT", "KEY_META"})


def is_valid_key_token(tok: object) -> bool:
    """A plain KEY_* / MOUSE_BUTTON_* token, or a chord of distinct modifiers plus one non-modifier key."""
    if not isinstance(tok, str):
        return False
    if "+" not in tok:
        return tok in VALID_KEY_TOKENS
    parts = tok.split("+")
    mods, key = parts[:-1], parts[-1]
    return (bool(mods) and len(set(mods)) == len(mods) and all(m in CHORD_MODIFIERS for m in mods)
            and key in VALID_KEYS and key not in CHORD_MODIFIERS)

# Standard Godot 4 @GlobalScope.JoyButton and JoyAxis (plus directional _NEG / _POS axis forms).
VALID_GAMEPAD_TOKENS: frozenset[str] = frozenset({
    "JOY_BUTTON_A",
    "JOY_BUTTON_B",
    "JOY_BUTTON_X",
    "JOY_BUTTON_Y",
    "JOY_BUTTON_BACK",
    "JOY_BUTTON_GUIDE",
    "JOY_BUTTON_START",
    "JOY_BUTTON_LEFT_STICK",
    "JOY_BUTTON_RIGHT_STICK",
    "JOY_BUTTON_LEFT_SHOULDER",
    "JOY_BUTTON_RIGHT_SHOULDER",
    "JOY_BUTTON_DPAD_UP",
    "JOY_BUTTON_DPAD_DOWN",
    "JOY_BUTTON_DPAD_LEFT",
    "JOY_BUTTON_DPAD_RIGHT",
    "JOY_BUTTON_MISC1",
    "JOY_BUTTON_PADDLE1",
    "JOY_BUTTON_PADDLE2",
    "JOY_BUTTON_PADDLE3",
    "JOY_BUTTON_PADDLE4",
    "JOY_BUTTON_TOUCHPAD",
    "JOY_AXIS_LEFT_X",
    "JOY_AXIS_LEFT_X_NEG",
    "JOY_AXIS_LEFT_X_POS",
    "JOY_AXIS_LEFT_Y",
    "JOY_AXIS_LEFT_Y_NEG",
    "JOY_AXIS_LEFT_Y_POS",
    "JOY_AXIS_RIGHT_X",
    "JOY_AXIS_RIGHT_X_NEG",
    "JOY_AXIS_RIGHT_X_POS",
    "JOY_AXIS_RIGHT_Y",
    "JOY_AXIS_RIGHT_Y_NEG",
    "JOY_AXIS_RIGHT_Y_POS",
    "JOY_AXIS_TRIGGER_LEFT",
    "JOY_AXIS_TRIGGER_RIGHT",
})


class InputError(Exception):
    """Raised on missing/unreadable files or malformed JSON."""


@dataclass(frozen=True)
class SchemaError:
    code: str
    subject: str
    message: str


@dataclass(frozen=True)
class RawKeyHit:
    file: str
    line: int
    col: int
    token: str
    function: str
    snippet: str
    context_lines: list[tuple[int, str]]


# ----------------------------------------------------------------------------------------------- JSON loading
PAD_CHORD_SEP = "+"
# Not on every pad: an action whose only pad binding uses one of these needs another route (E11).
NONSTANDARD_PAD_TOKENS = frozenset({
    "JOY_BUTTON_PADDLE1", "JOY_BUTTON_PADDLE2", "JOY_BUTTON_PADDLE3", "JOY_BUTTON_PADDLE4",
    "JOY_BUTTON_TOUCHPAD", "JOY_BUTTON_MISC1", "JOY_BUTTON_GUIDE",
})


def pad_chord_parts(tok: object) -> tuple[str, str] | None:
    """(modifier, base) of a valid pad chord token, else None."""
    if not isinstance(tok, str) or PAD_CHORD_SEP not in tok:
        return None
    parts = tok.split(PAD_CHORD_SEP)
    if len(parts) != 2:
        return None
    mod, base = parts[0].strip(), parts[1].strip()
    if not mod.startswith("JOY_BUTTON_") or mod not in VALID_GAMEPAD_TOKENS or base not in VALID_GAMEPAD_TOKENS or mod == base:
        return None
    return mod, base


def is_valid_gamepad_token(tok: object) -> bool:
    if not isinstance(tok, str):
        return False
    if PAD_CHORD_SEP in tok:
        return pad_chord_parts(tok) is not None
    return tok in VALID_GAMEPAD_TOKENS


def is_standard_pad_token(tok: object) -> bool:
    if not is_valid_gamepad_token(tok):
        return False
    parts = pad_chord_parts(tok)
    toks = parts if parts is not None else (tok,)
    return not any(t in NONSTANDARD_PAD_TOKENS for t in toks)


def is_debug_action(act: dict) -> bool:
    ctx = normalize_contexts(act.get("context")) or []
    return act.get("group") == "debug" or (len(ctx) == 1 and ctx[0] == "debug")


def check_pad_layers_and_routes(actions: list[Any]) -> list[SchemaError]:
    """E10 (hold action on a layer modifier), E11 (no standard pad route), E12 (bad pad_route)."""
    errors: list[SchemaError] = []
    by_id: dict[str, dict] = {}
    for act in actions:
        if isinstance(act, dict) and isinstance(act.get("id"), str):
            by_id.setdefault(act["id"], act)
    # modifier token -> contexts it layers in
    mod_ctx: dict[str, set[str]] = defaultdict(set)
    for act in by_id.values():
        parts = pad_chord_parts(act.get("gamepad"))
        if parts is not None:
            mod_ctx[parts[0]].update(normalize_contexts(act.get("context")) or [])
    for aid, act in by_id.items():
        pad = act.get("gamepad")
        if act.get("mode") == "hold" and isinstance(pad, str) and pad in mod_ctx:
            shared = set(normalize_contexts(act.get("context")) or []) & mod_ctx[pad]
            if shared:
                errors.append(SchemaError("E10", aid, f"hold action on {pad}, a layer modifier in context '{sorted(shared)[0]}'"))
    for aid, act in by_id.items():
        if "pad_route" in act:
            route = act["pad_route"]
            if not isinstance(route, list) or not route or any(not isinstance(r, str) or r not in by_id or r == aid for r in route):
                errors.append(SchemaError("E12", aid, f"invalid pad_route {route!r} (non-empty list of other action ids)"))
    for aid, act in by_id.items():
        if is_debug_action(act):
            continue
        if is_standard_pad_token(act.get("gamepad")):
            continue
        route = act.get("pad_route")
        if isinstance(route, list) and route and all(isinstance(r, str) and r in by_id and is_standard_pad_token(by_id[r].get("gamepad")) for r in route):
            continue
        errors.append(SchemaError("E11", aid, f"no standard pad route (gamepad {act.get('gamepad')!r}, pad_route {act.get('pad_route')!r})"))
    return errors


def load_actions_json(path: str) -> tuple[Any, list[SchemaError]]:
    """Load actions JSON, catching duplicate keys inside any JSON object."""
    dup_errors: list[SchemaError] = []

    def _no_dups(pairs: list[tuple[str, Any]]) -> dict[str, Any]:
        obj: dict[str, Any] = {}
        for k, v in pairs:
            if k in obj:
                dup_errors.append(SchemaError("E01", k, f"duplicate JSON key '{k}' in object"))
            obj[k] = v
        return obj

    try:
        with open(path, encoding="utf-8") as fh:
            raw = fh.read()
    except FileNotFoundError as exc:
        raise InputError(f"missing file: {path}") from exc
    except OSError as exc:
        raise InputError(f"cannot read {path}: {exc}") from exc

    if raw.startswith("\ufeff"):
        dup_errors.append(SchemaError("E01", "bom", "UTF-8 byte-order mark (BOM) not allowed"))
        raw = raw.lstrip("\ufeff")

    try:
        data = json.loads(raw, object_pairs_hook=_no_dups)
    except json.JSONDecodeError as exc:
        raise InputError(f"malformed JSON in {path}: {exc}") from exc
    return data, dup_errors


# ----------------------------------------------------------------------------------------------- schema check
def normalize_contexts(raw_ctx: Any) -> list[str] | None:
    """Normalize string or list-of-strings context into a list, or None if invalid type."""
    if isinstance(raw_ctx, str):
        return [raw_ctx]
    if isinstance(raw_ctx, list) and raw_ctx and all(isinstance(x, str) for x in raw_ctx):
        return list(raw_ctx)
    return None


def validate_actions(data: Any, initial_errors: list[SchemaError] | None = None) -> tuple[list[SchemaError], dict[str, Any]]:
    """Validate actions.json schema and return (errors, stats)."""
    errors: list[SchemaError] = list(initial_errors or [])
    stats: dict[str, Any] = {
        "action_count": 0,
        "by_context": {c: 0 for c in REQUIRED_CONTEXTS},
        "by_group": {},
        "hold_actions": [],
        "hold_toggle_actions": [],
        "remappable_count": 0,
        "gamepad_bound_count": 0,
    }

    if not isinstance(data, dict):
        errors.append(SchemaError("E01", "$", "root value must be a JSON object"))
        return errors, stats

    fmt = data.get("format")
    if not isinstance(fmt, str) or not fmt.startswith("realm-input-actions/"):
        errors.append(SchemaError("E01", "format", "expected 'format' starting with 'realm-input-actions/'"))

    ver = data.get("version")
    if not isinstance(ver, int) or isinstance(ver, bool) or ver < 1:
        errors.append(SchemaError("E01", "version", "expected positive integer 'version'"))

    contexts_obj = data.get("contexts")
    declared_contexts: set[str] = set()
    if not isinstance(contexts_obj, dict):
        errors.append(SchemaError("E01", "contexts", "'contexts' must be a JSON object"))
    else:
        for req in REQUIRED_CONTEXTS:
            desc = contexts_obj.get(req)
            if not isinstance(desc, str) or not desc.strip():
                errors.append(SchemaError("E01", f"contexts.{req}", f"required context '{req}' missing or empty description"))
        for ctx_name in contexts_obj:
            if ctx_name not in REQUIRED_CONTEXTS:
                errors.append(SchemaError("E01", f"contexts.{ctx_name}", f"unknown context '{ctx_name}' (allowed: {', '.join(REQUIRED_CONTEXTS)})"))
            else:
                declared_contexts.add(ctx_name)
    valid_contexts = declared_contexts or set(REQUIRED_CONTEXTS)

    groups_obj = data.get("groups")
    declared_groups: set[str] = set()
    if not isinstance(groups_obj, dict) or not groups_obj:
        errors.append(SchemaError("E01", "groups", "'groups' must be a non-empty JSON object"))
    else:
        for grp, desc in groups_obj.items():
            if not isinstance(grp, str) or not ACTION_ID_RE.match(grp):
                errors.append(SchemaError("E01", f"groups.{grp}", f"invalid group id '{grp}'"))
            elif not isinstance(desc, str) or not desc.strip():
                errors.append(SchemaError("E01", f"groups.{grp}", f"group '{grp}' must have a non-empty description"))
            else:
                declared_groups.add(grp)

    actions = data.get("actions")
    if not isinstance(actions, list) or not actions:
        errors.append(SchemaError("E01", "actions", "'actions' must be a non-empty JSON list"))
        return errors, stats

    seen_ids: dict[str, int] = {}
    ctx_key_owner: dict[tuple[str, str], str] = {}
    ctx_pad_owner: dict[tuple[str, str], str] = {}
    group_counts: Counter[str] = Counter()

    for idx, act in enumerate(actions):
        label_ref = f"actions[{idx}]"
        if not isinstance(act, dict):
            errors.append(SchemaError("E02", label_ref, "action entry must be a JSON object"))
            continue

        aid = act.get("id")
        if isinstance(aid, str) and aid.strip():
            label_ref = aid

        missing = [f for f in REQUIRED_ACTION_FIELDS if f not in act]
        for field_name in missing:
            errors.append(SchemaError("E02", label_ref, f"missing required field '{field_name}'"))

        # id
        if "id" in act:
            if not isinstance(aid, str) or not ACTION_ID_RE.match(aid):
                errors.append(SchemaError("E02", label_ref, f"invalid action id {aid!r} (must be lowercase snake_case)"))
            elif aid in seen_ids:
                errors.append(SchemaError("E03", aid, f"duplicate action id '{aid}' (first at actions[{seen_ids[aid]}], again at actions[{idx}])"))
            else:
                seen_ids[aid] = idx

        # label & doc
        for text_field in ("label", "doc"):
            if text_field in act:
                val = act[text_field]
                if not isinstance(val, str) or not val.strip():
                    errors.append(SchemaError("E02", label_ref, f"'{text_field}' must be a non-empty string"))

        # remappable & allow_toggle booleans
        for bool_field in ("remappable", "allow_toggle"):
            if bool_field in act and not isinstance(act[bool_field], bool):
                errors.append(SchemaError("E02", label_ref, f"'{bool_field}' must be a boolean"))

        # group
        grp = act.get("group")
        if "group" in act:
            if not isinstance(grp, str) or (declared_groups and grp not in declared_groups):
                errors.append(SchemaError("E04", label_ref, f"unknown group {grp!r} (declared: {', '.join(sorted(declared_groups))})"))
            else:
                group_counts[grp] += 1

        # context
        act_contexts: list[str] = []
        if "context" in act:
            norm_ctx = normalize_contexts(act["context"])
            if norm_ctx is None:
                errors.append(SchemaError("E04", label_ref, "'context' must be a context string or non-empty list of context strings"))
            else:
                seen_ctx: set[str] = set()
                for c in norm_ctx:
                    if c not in valid_contexts:
                        errors.append(SchemaError("E04", label_ref, f"invalid context {c!r} (allowed: {', '.join(REQUIRED_CONTEXTS)})"))
                    elif c in seen_ctx:
                        errors.append(SchemaError("E04", label_ref, f"duplicate context {c!r} on action"))
                    else:
                        seen_ctx.add(c)
                        act_contexts.append(c)

        # mode & allow_toggle consistency
        mode = act.get("mode")
        if "mode" in act:
            if not isinstance(mode, str) or mode not in VALID_MODES:
                errors.append(SchemaError("E05", label_ref, f"invalid mode {mode!r} (allowed: {', '.join(VALID_MODES)})"))
            elif act.get("allow_toggle") is True and mode != "hold":
                errors.append(SchemaError("E05", label_ref, f"allow_toggle=true is only valid for mode='hold', not mode={mode!r}"))

        # default_keys
        valid_act_keys: list[str] = []
        if "default_keys" in act:
            dkeys = act["default_keys"]
            if not isinstance(dkeys, list) or not dkeys:
                errors.append(SchemaError("E06", label_ref, "'default_keys' must be a non-empty list of Godot KEY_* / MOUSE_BUTTON_* tokens"))
            else:
                seen_local_keys: set[str] = set()
                for k in dkeys:
                    if not is_valid_key_token(k):
                        errors.append(SchemaError("E06", label_ref, f"invalid key/mouse token {k!r}"))
                    elif k in seen_local_keys:
                        errors.append(SchemaError("E06", label_ref, f"duplicate key token {k!r} in default_keys"))
                    else:
                        seen_local_keys.add(k)
                        valid_act_keys.append(k)

        # gamepad
        pad = act.get("gamepad")
        valid_pad: str | None = None
        if "gamepad" in act and pad is not None:
            if not is_valid_gamepad_token(pad):
                errors.append(SchemaError("E07", label_ref, f"invalid gamepad token {pad!r} (must be null, Godot JOY_BUTTON_* / JOY_AXIS_*, or a chord MOD+BASE)"))
            else:
                valid_pad = pad

        # Same-context key collision check (cross-context reuse is allowed!)
        for c in act_contexts:
            stats["by_context"][c] = stats["by_context"].get(c, 0) + 1
            for k in valid_act_keys:
                prev = ctx_key_owner.get((c, k))
                if prev is not None and prev != label_ref:
                    errors.append(SchemaError("E08", label_ref, f"key collision in context '{c}': {k} already bound to '{prev}'"))
                else:
                    ctx_key_owner[(c, k)] = label_ref
            if valid_pad is not None:
                prev_pad = ctx_pad_owner.get((c, valid_pad))
                if prev_pad is not None and prev_pad != label_ref:
                    errors.append(SchemaError("E09", label_ref, f"gamepad collision in context '{c}': {valid_pad} already bound to '{prev_pad}'"))
                else:
                    ctx_pad_owner[(c, valid_pad)] = label_ref

        stats["action_count"] += 1
        if mode == "hold" and isinstance(aid, str):
            stats["hold_actions"].append(aid)
            if act.get("allow_toggle") is True:
                stats["hold_toggle_actions"].append(aid)
        if act.get("remappable") is True:
            stats["remappable_count"] += 1
        if valid_pad is not None:
            stats["gamepad_bound_count"] += 1

    errors.extend(check_pad_layers_and_routes(actions))
    stats["by_group"] = dict(sorted(group_counts.items()))
    return errors, stats


# ----------------------------------------------------------------------------------------------- GDScript scanner
def strip_gdscript_comments_and_strings(source: str) -> str:
    """Replace GDScript comments and string literal contents with spaces while keeping every newline.

    Supports:
      - # line comments
      - triple-quoted multi-line strings (\"\"\"...\"\"\" and '''...''')
      - single-line quoted strings (\"...\" and '...') with backslash escapes
      - raw strings (r\"...\" and r'...') where backslashes do not escape the closing quote
      - StringName (&\"...\") and NodePath (^\"...\") literals (handled naturally at the quote)
    """
    out: list[str] = []
    n = len(source)
    i = 0
    while i < n:
        ch = source[i]

        # Line comment
        if ch == "#":
            while i < n and source[i] != "\n":
                out.append(" ")
                i += 1
            continue

        # Raw string prefix r"..." or r'...'
        is_raw = False
        if ch == "r" and i + 1 < n and source[i + 1] in ('"', "'"):
            prev = source[i - 1] if i > 0 else " "
            if not (prev.isalnum() or prev == "_"):
                is_raw = True
                out.append(" ")
                i += 1
                ch = source[i]

        # String literal
        if ch in ('"', "'"):
            quote = ch
            # Triple-quoted string?
            if i + 2 < n and source[i + 1] == quote and source[i + 2] == quote:
                out.extend((" ", " ", " "))
                i += 3
                while i < n:
                    if source[i] == "\n":
                        out.append("\n")
                        i += 1
                    elif not is_raw and source[i] == "\\" and i + 1 < n:
                        out.append(" ")
                        out.append("\n" if source[i + 1] == "\n" else " ")
                        i += 2
                    elif i + 2 < n and source[i] == quote and source[i + 1] == quote and source[i + 2] == quote:
                        out.extend((" ", " ", " "))
                        i += 3
                        break
                    else:
                        out.append(" ")
                        i += 1
                continue

            # Single-line string
            out.append(" ")
            i += 1
            while i < n:
                c2 = source[i]
                if c2 == "\n":
                    out.append("\n")
                    i += 1
                    break
                if not is_raw and c2 == "\\" and i + 1 < n:
                    out.append(" ")
                    out.append("\n" if source[i + 1] == "\n" else " ")
                    i += 2
                    continue
                out.append(" ")
                i += 1
                if c2 == quote:
                    break
            continue

        out.append(ch)
        i += 1

    return "".join(out)


def _is_input_layer(rel_posix: str, input_layer: frozenset[str]) -> bool:
    base = os.path.basename(rel_posix)
    return base in input_layer or rel_posix in input_layer


def scan_gdscript_file(path: str, rel_posix: str) -> list[RawKeyHit]:
    """Scan a single GDScript file for raw KEY_* / MOUSE_BUTTON_* checks."""
    with open(path, encoding="utf-8", errors="replace") as fh:
        raw = fh.read()

    stripped = strip_gdscript_comments_and_strings(raw)
    raw_lines = raw.splitlines()
    stripped_lines = stripped.splitlines()

    hits: list[RawKeyHit] = []
    cur_func = "<top-level>"

    for lineno, sline in enumerate(stripped_lines, start=1):
        fm = FUNC_DEF_RE.match(sline)
        if fm:
            cur_func = fm.group(1)
        elif sline and not sline[0].isspace() and sline.startswith(("const ", "var ", "enum ", "signal ", "class ", "class_name ", "extends ")):
            cur_func = "<top-level>"

        for m in RAW_TOKEN_RE.finditer(sline):
            start_ctx = max(1, lineno - 1)
            end_ctx = min(len(raw_lines), lineno + 1)
            ctx_lines = [(ln, raw_lines[ln - 1]) for ln in range(start_ctx, end_ctx + 1)]
            hits.append(
                RawKeyHit(
                    file=rel_posix,
                    line=lineno,
                    col=m.start() + 1,
                    token=m.group(1),
                    function=cur_func,
                    snippet=raw_lines[lineno - 1].strip(),
                    context_lines=ctx_lines,
                )
            )
    return hits


def scan_paths(
    scan_dirs: list[str],
    root: str,
    input_layer: frozenset[str] = DEFAULT_INPUT_LAYER,
    skip_dirs: frozenset[str] = SKIP_DIRS,
) -> tuple[list[RawKeyHit], list[str], int]:
    """Scan all *.gd files under scan_dirs; return (hits, skipped_input_layer, files_scanned)."""
    root_abs = os.path.abspath(root)
    hits: list[RawKeyHit] = []
    skipped_layer: list[str] = []
    files_scanned = 0
    seen_files: set[str] = set()

    for target in scan_dirs:
        if not os.path.exists(target):
            raise InputError(f"scan path not found: {target}")
        if os.path.isfile(target):
            candidates = [target] if target.endswith(".gd") else []
        else:
            candidates = []
            for dirpath, dirnames, filenames in os.walk(target):
                dirnames[:] = sorted(d for d in dirnames if d not in skip_dirs)
                for fn in sorted(filenames):
                    if fn.endswith(".gd"):
                        candidates.append(os.path.join(dirpath, fn))

        for full in candidates:
            full_abs = os.path.abspath(full)
            if full_abs in seen_files:
                continue
            seen_files.add(full_abs)
            try:
                rel = os.path.relpath(full_abs, root_abs)
            except ValueError:
                rel = full_abs
            rel_posix = rel.replace("\\", "/")
            if _is_input_layer(rel_posix, input_layer):
                skipped_layer.append(rel_posix)
                continue
            files_scanned += 1
            hits.extend(scan_gdscript_file(full_abs, rel_posix))

    skipped_layer.sort()
    hits.sort(key=lambda h: (h.file, h.line, h.col, h.token))
    return hits, skipped_layer, files_scanned


# ----------------------------------------------------------------------------------------------- Markdown report
def _md_escape(text: str) -> str:
    return text.replace("|", "\\|").replace("`", "'")


def _plural(count: int, singular: str, plural: str | None = None) -> str:
    word = singular if count == 1 else (plural or f"{singular}s")
    return f"{count} {word}"


def render_markdown(
    data_path: str,
    errors: list[SchemaError],
    stats: dict[str, Any],
    hits: list[RawKeyHit],
    skipped_layer: list[str],
    files_scanned: int,
    scan_dirs: list[str],
    strict_raw: bool,
) -> str:
    failed = bool(errors) or (strict_raw and bool(hits))
    status = "FAIL" if failed else "PASS"
    unique_files = sorted({h.file for h in hits})
    unique_lines = {(h.file, h.line) for h in hits}

    lines: list[str] = [
        f"# Input actions & raw-key lint report (input_lint {TOOL_VERSION})",
        "",
        f"**Status: {status}** - {_plural(len(errors), 'schema error')}, "
        f"{_plural(len(hits), 'raw-key token match', 'raw-key token matches')} across "
        f"{_plural(len(unique_lines), 'line')} in {_plural(len(unique_files), 'file')}"
        + (" (`--strict-raw`)" if strict_raw else " (raw-key sites reported without failing)"),
        "",
        "## Action table summary",
        "",
        f"- Data file: `{data_path.replace(chr(92), '/')}`",
        f"- Total actions: **{stats['action_count']}** "
        f"(remappable: {stats['remappable_count']}, direct gamepad bound: {stats['gamepad_bound_count']})",
        "- Actions active per context: "
        + ", ".join(f"`{c}`={stats['by_context'].get(c, 0)}" for c in REQUIRED_CONTEXTS),
        "- Actions per group: "
        + (", ".join(f"`{g}`={n}" for g, n in stats["by_group"].items()) or "none"),
        f"- Toggleable hold actions (`mode=hold`, `allow_toggle=true`, for JOB-032): "
        + (", ".join(f"`{a}`" for a in stats["hold_toggle_actions"]) or "none"),
        "",
        f"## Schema errors ({len(errors)})",
        "",
    ]

    if errors:
        for err in errors:
            lines.append(f"- **{err.code}** `{err.subject}`: {err.message}")
    else:
        lines.append("- none")

    lines.extend([
        "",
        "## Raw-key GDScript scan",
        "",
        f"- Scanned roots: {', '.join(f'`{d}`' for d in scan_dirs) if scan_dirs else 'none'}",
        f"- Non-input-layer `.gd` files scanned: **{files_scanned}** (skipped dirs: `tests/`, `.godot/`, `bin/`, `results/`)",
        f"- Designated input-layer files skipped ({len(skipped_layer)}): "
        + (", ".join(f"`{p}`" for p in skipped_layer) if skipped_layer else "none"),
        f"- Raw `KEY_*` / `MOUSE_BUTTON_*` matches outside input layer: **{len(hits)}** "
        f"({len(unique_lines)} distinct source lines in {len(unique_files)} files)",
        "",
    ])

    if not hits:
        lines.append("- No raw-key call sites found outside the designated input layer.")
    else:
        by_file: dict[str, list[RawKeyHit]] = defaultdict(list)
        for h in hits:
            by_file[h.file].append(h)

        lines.extend([
            "### Summary by file",
            "",
            "| File | Matches | Lines | Distinct tokens |",
            "|---|---:|---:|---|",
        ])
        for fpath, fhits in sorted(by_file.items()):
            flines = len({h.line for h in fhits})
            ftoks = sorted({h.token for h in fhits})
            tok_preview = ", ".join(f"`{t}`" for t in ftoks[:8])
            if len(ftoks) > 8:
                tok_preview += f", ... (+{len(ftoks) - 8} more)"
            lines.append(f"| `{fpath}` | {len(fhits)} | {flines} | {tok_preview} |")

        lines.extend(["", "### Call sites", ""])
        for fpath, fhits in sorted(by_file.items()):
            lines.extend([
                f"#### `{fpath}` ({_plural(len(fhits), 'match', 'matches')})",
                "",
                "| Line | Function | Token | Code |",
                "|---:|---|---|---|",
            ])
            for h in fhits:
                snip = _md_escape(h.snippet)
                if len(snip) > 120:
                    snip = snip[:117] + "..."
                lines.append(f"| {h.line} | `{h.function}` | `{h.token}` | `{snip}` |")
            lines.append("")

    return "\n".join(lines).rstrip() + "\n"


# ----------------------------------------------------------------------------------------------- CLI
def main(argv: list[str] | None = None) -> int:
    ap = argparse.ArgumentParser(
        description="Validate data/input/actions.json and report raw KEY_*/MOUSE_BUTTON_* checks in GDScript.",
    )
    ap.add_argument("--data", default="data/input/actions.json", help="Path to actions.json (default: data/input/actions.json)")
    ap.add_argument("--scan", nargs="*", default=[], help="GDScript directories or files to scan for raw KEY_*/MOUSE_BUTTON_* checks")
    ap.add_argument("--out", default=None, help="Write Markdown report to this path")
    ap.add_argument("--json", default=None, help="Write JSON report to this path")
    ap.add_argument("--strict-raw", action="store_true", help="Exit 1 if any raw-key check is found outside the input layer")
    ap.add_argument(
        "--input-layer",
        nargs="*",
        default=None,
        help="Additional designated input-layer filenames or POSIX relative paths to exempt from raw-key reporting",
    )
    ap.add_argument("--root", default=".", help="Workspace root for relative paths in reports (default: .)")
    args = ap.parse_args(argv)

    try:
        data, load_errors = load_actions_json(args.data)
        errors, stats = validate_actions(data, load_errors)
        layer = DEFAULT_INPUT_LAYER | frozenset(p.replace("\\", "/") for p in (args.input_layer or []))
        hits, skipped_layer, files_scanned = scan_paths(args.scan, args.root, input_layer=layer)
    except InputError as exc:
        print(f"input_lint: {exc}", file=sys.stderr)
        return 2

    md = render_markdown(
        data_path=args.data,
        errors=errors,
        stats=stats,
        hits=hits,
        skipped_layer=skipped_layer,
        files_scanned=files_scanned,
        scan_dirs=args.scan,
        strict_raw=args.strict_raw,
    )

    if args.out:
        out_dir = os.path.dirname(os.path.abspath(args.out))
        if out_dir:
            os.makedirs(out_dir, exist_ok=True)
        with open(args.out, "w", encoding="utf-8", newline="\n") as fh:
            fh.write(md)

    if args.json:
        js_dir = os.path.dirname(os.path.abspath(args.json))
        if js_dir:
            os.makedirs(js_dir, exist_ok=True)
        payload = {
            "tool_version": TOOL_VERSION,
            "status": "FAIL" if (errors or (args.strict_raw and hits)) else "PASS",
            "strict_raw": args.strict_raw,
            "summary": {
                **stats,
                "schema_errors": len(errors),
                "files_scanned": files_scanned,
                "skipped_input_layer": len(skipped_layer),
                "raw_hits": len(hits),
                "raw_lines": len({(h.file, h.line) for h in hits}),
                "raw_files": len({h.file for h in hits}),
            },
            "errors": [asdict(e) for e in errors],
            "skipped_input_layer": skipped_layer,
            "raw_hits": [asdict(h) for h in hits],
        }
        with open(args.json, "w", encoding="utf-8", newline="\n") as fh:
            json.dump(payload, fh, indent=2)
            fh.write("\n")

    unique_lines = len({(h.file, h.line) for h in hits})
    unique_files = len({h.file for h in hits})
    print(
        f"input_lint: {stats['action_count']} actions ({len(stats['hold_toggle_actions'])} toggleable hold); "
        f"{len(errors)} schema errors; "
        f"{len(hits)} raw-key matches ({unique_lines} lines across {unique_files} files in {files_scanned} scanned)"
    )
    for err in errors[:40]:
        print(f"  {err.code} {err.subject}: {err.message}")
    if len(errors) > 40:
        print(f"  ... {len(errors) - 40} more schema errors")
    if args.out:
        print(f"report: {args.out}")

    if errors:
        return 1
    if args.strict_raw and hits:
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
