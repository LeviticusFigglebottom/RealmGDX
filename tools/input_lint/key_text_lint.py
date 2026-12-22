#!/usr/bin/env python3
"""Key text lint: no key's name in a player-facing sentence.

A sentence the player reads asks for an action, never a key: the key is whatever the player bound, and a pad
player has no "E". Sentences write the action as a marker, `[@interact]`, and `InputPrompt.fill(text, slot)`
(game/core/input_prompt.gd) puts the present key or pad glyph in its place when the text is drawn.

This lint reads every string literal in `game/` GDScript, scenes and resources (tests excluded) and every string in
`data/` JSON, and flags:

  K01  a bracketed key cap:       "[E] Talk", "Close [Esc]", "WAYPOST [F7]", "[Shift]"
  K02  a verb before a key name:   "Press E", "press Esc", "hold Shift", "tap Space", "Ctrl+S"
  K03  a key name before an act:   "Esc to close", "F5 to save", "Tab: next"
  K04  a function key anywhere:    "F7", "F12" (function keys are never words)
  K05  a hotkey field:             "hotkey": "J", a sentence's {"key": "E"} parameter

    python3 -I -B tools/input_lint/key_text_lint.py check          # exit 1 on any finding
    python3 -I -B tools/input_lint/key_text_lint.py report         # every finding, one per line

Allowed (ALLOW below, each with its reason): the key-name tables that turn an InputEvent into a cap's word, and
developer-only text that no player build shows.
"""
from __future__ import annotations

import argparse
import json
import re
import sys
from dataclasses import dataclass
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
# tests: fixtures may plant key names on purpose. tools: capture/showcase scripts that render docs screenshots, never
# run in a player build. addons: third-party.
SKIP_DIRS = {".godot", "bin", "results", ".git", "__pycache__", "tests", "addons", "tools"}
TEXT_EXT = {".gd", ".tscn", ".tres"}

# Key names a sentence might spell. Single letters and digits only count inside brackets or after a verb.
NAMED = r"(?:Esc|Escape|Tab|Space|Spacebar|Enter|Return|Shift|Ctrl|Control|Alt|Backspace|Caps\s?Lock|Del|Delete|Insert|Home|End|PgUp|PgDn|Page\s?Up|Page\s?Down|LMB|RMB|MMB|F(?:[1-9]|1[0-2]))"
KEY = r"(?:" + NAMED + r"|[A-Z]|[0-9])"
KEY_NO_DIGIT = r"(?:" + NAMED + r"|[A-Z])"
# Not after a word character or a closing bracket: `causes[0]`, `u8[2]`, `a[i][J]` are indexes, not caps.
K01 = re.compile(r"(?<![\w\]\)])\[\s*(" + KEY_NO_DIGIT + r")(?:\s*[/+]\s*" + KEY_NO_DIGIT + r")*\s*\]")
K02 = re.compile(r"\b(?:press|presses|pressing|pressed|hold|holding|tap|tapping|hit|release|releasing|push)\s+(?:the\s+)?(?:key\s+)?["
                 r"'`]?(" + KEY_NO_DIGIT + r")\b(?![a-z'’])", re.I)
K02B = re.compile(r"\b(?:Shift|Ctrl|Alt)\s*\+\s*(?:[A-Z0-9]\b|" + NAMED + r"|Click|click|Wheel|wheel)")
# "Return to title", "Home to the wardens", "End to end": words first; only the unmistakable key names here.
NAMED_K03 = r"(?:Esc|Escape|Tab|Space|Spacebar|Shift|Ctrl|Alt|Backspace|Caps\s?Lock|PgUp|PgDn|LMB|RMB|MMB|F(?:[1-9]|1[0-2]))"
K03 = re.compile(r"(?<![\w-])(" + NAMED_K03 + r")\s+(?:to|toggles|opens|closes|cycles|switches)\s+[a-z]")
K04 = re.compile(r"(?<![\w-])F(?:[1-9]|1[0-2])(?![\w-])")
# A hint footer: "E choose · Esc close", "WASD Move · RMB Look", "1–9 choose · Esc leave". Each "·" piece that starts
# with a key name followed by a word is a key in a sentence.
K06_PIECE = re.compile(r"^\s*(?:" + NAMED + r"|[A-Z]|WASD|[0-9][-–][0-9]|Mouse\s?\d)\s+[A-Za-z]")
HOTKEY_FIELDS = {"hotkey", "key_hint", "keyhint", "shortcut_label"}
# JSON fields that are developer documentation across data/ (never drawn): skipped.
DOC_FIELDS = {"doc", "_doc", "docs", "comment", "_comment", "_note", "note_dev", "dev_note", "_why", "rationale"}
# GDScript calls whose strings go to the log, not to the player.
LOG_CALL = re.compile(r"\b(?:print|prints|printerr|print_rich|print_verbose|push_warning|push_error|assert)\s*\(")
# A long string with no space is data (base64 meshes, ids), not a sentence.
_BLOB = re.compile(r"^\S{48,}$")

# The case-sensitive single letters/digits after a verb must be capitals ("press E", not "press a lever").
_LETTER = re.compile(r"^[A-Z0-9]$")

# file -> reason. A finding in these files is not counted.
ALLOW = {
    "game/ui/kit/ui_keycap.gd": "the key-word table itself: it turns an InputEvent into the cap's word (KEYCAP_WORDS, PAD_BUTTONS)",
    "game/core/input_prompt.gd": "the resolver: its doc names the legacy markers it replaces",
    "game/ui/dev_console.gd": "developer console: not shown in player builds",
}
# (file, substring) -> reason: one string inside a file that is otherwise checked.
ALLOW_LINES: dict[tuple[str, str], str] = {
    ("game/scenes/valley/valley_rank_verbs.gd", "Shift paid"): "a work shift (wages paid), not the Shift key",
}
# (file, JSON key on the path) -> reason: a JSON subtree that is developer notes, not drawn.
ALLOW_FIELDS: dict[tuple[str, str], str] = {
    ("data/input/actions.json", "contexts"): "context descriptions for developers (InputBinder never draws them)",
    ("data/combat/input_modes.json", "bindings"): "design notes; CombatData reads only the numbers of this file",
}
# A "key" parameter handed to a sentence ("[{key}] {verb}") must be the bound key, not a letter written in code.
GD_KEY_PARAM = re.compile(r'"key"\s*:\s*"(?:[A-Z]|' + NAMED + r')"')
GD_HOTKEY = re.compile(r'"(' + "|".join(sorted(HOTKEY_FIELDS)) + r')"\s*:\s*"([^"]+)"')


@dataclass
class Finding:
    path: str
    line: int
    rule: str
    text: str

    def __str__(self) -> str:
        return f"{self.rule} {self.path}:{self.line}: {self.text[:140]}"


def gd_strings(line: str):
    """String literals of one GDScript line (comments dropped). Yields (text)."""
    i, n = 0, len(line)
    while i < n:
        ch = line[i]
        if ch == "#":
            return
        if ch in "\"'":
            q = ch
            # &"..." StringName and ^"..." NodePath: ids, not text
            is_id = i > 0 and line[i - 1] in "&^"
            j = i + 1
            buf = []
            while j < n and line[j] != q:
                if line[j] == "\\" and j + 1 < n:
                    buf.append(line[j:j + 2]); j += 2; continue
                buf.append(line[j]); j += 1
            if not is_id:
                yield "".join(buf)
            i = j + 1
            continue
        i += 1


def scene_strings(line: str):
    """Text-carrying properties of a .tscn/.tres line."""
    m = re.match(r'\s*(text|tooltip_text|placeholder_text|title|label|description)\s*=\s*"(.*)"\s*$', line)
    if m:
        yield m.group(2)


def check_text(s: str, key_field: str = ""):
    """Rule ids that fire on one string."""
    out = []
    if key_field.lower() in DOC_FIELDS or _BLOB.match(s):
        return out
    if key_field.lower() in HOTKEY_FIELDS and s.strip()  and "[@" not in s:
        out.append("K05")
    if K01.search(s):
        out.append("K01")
    for m in K02.finditer(s):
        k = m.group(1)
        if len(k) == 1 and not _LETTER.match(k):
            continue
        out.append("K02")
        break
    if "K02" not in out and K02B.search(s):
        out.append("K02")
    if K03.search(s):
        out.append("K03")
    if "·" in s and any(K06_PIECE.match(piece) and not piece.strip().startswith(("A ", "I ")) for piece in s.split("·")):
        out.append("K06")
    if K04.search(s) and "K01" not in out and "K02" not in out and "K03" not in out:
        out.append("K04")
    return out


def _json_walk(node, path=()):
    """(path of keys, string) for every string value."""
    if isinstance(node, dict):
        for k, v in node.items():
            if isinstance(v, str):
                yield path + (k,), v
            else:
                yield from _json_walk(v, path + (k,))
    elif isinstance(node, list):
        for v in node:
            if isinstance(v, str):
                yield path, v
            else:
                yield from _json_walk(v, path)


def _skipped(rel: str) -> bool:
    parts = rel.split("/")
    return bool(SKIP_DIRS.intersection(parts[:-1])) or parts[-1].startswith("test_")


def scan(root: Path = ROOT, tops=("game", "data")):
    found: list[Finding] = []
    for top in tops:
        base = root / top
        if not base.exists():
            continue
        for p in sorted(base.rglob("*")):
            if not p.is_file():
                continue
            rel = p.relative_to(root).as_posix()
            if _skipped(rel) or rel in ALLOW:
                continue
            if p.suffix in TEXT_EXT:
                lines = p.read_text(encoding="utf-8", errors="replace").splitlines()
                pick = gd_strings if p.suffix == ".gd" else scene_strings
                for n, raw in enumerate(lines, 1):
                    if p.suffix == ".gd" and LOG_CALL.search(raw.split("#", 1)[0]):
                        continue
                    if p.suffix == ".gd":
                        for m in GD_HOTKEY.finditer("" if raw.lstrip().startswith("#") else raw):
                            if "[@" not in m.group(2):
                                found.append(Finding(rel, n, "K05", m.group(0)))
                        for m in GD_KEY_PARAM.finditer("" if raw.lstrip().startswith("#") else raw):
                            found.append(Finding(rel, n, "K05", m.group(0)))
                    for s in pick(raw):
                        for rule in check_text(s):
                            if any(f == rel and sub in s for (f, sub) in ALLOW_LINES):
                                continue
                            found.append(Finding(rel, n, rule, s))
            elif p.suffix == ".json":
                text = p.read_text(encoding="utf-8", errors="replace")
                try:
                    doc = json.loads(text)
                except ValueError:
                    continue
                lines = text.splitlines()
                for path, s in _json_walk(doc):
                    if any(f == rel and k in path for (f, k) in ALLOW_FIELDS):
                        continue
                    for rule in check_text(s, path[-1] if path else ""):
                        if any(f == rel and sub in s for (f, sub) in ALLOW_LINES):
                            continue
                        found.append(Finding(rel, _line_of(lines, s), rule, s))
    return found


def _line_of(lines, s: str) -> int:
    needle = json.dumps(s)[1:-1][:60]
    for i, l in enumerate(lines, 1):
        if needle in l:
            return i
    return 0


def main(argv=None) -> int:
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    ap.add_argument("--root", type=Path, default=ROOT)
    ap.add_argument("cmd", choices=["check", "report"], nargs="?", default="check")
    args = ap.parse_args(argv)
    found = scan(args.root)
    for f in found:
        print(f)
    print(f"{len(found)} key name(s) in player-facing text (write [@action]; InputPrompt.fill shows the bound key)")
    if args.cmd == "report":
        return 0
    return 1 if found else 0


if __name__ == "__main__":
    sys.exit(main())
