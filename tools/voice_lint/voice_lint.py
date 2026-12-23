#!/usr/bin/env python3
"""Voice lint: the countable part of docs/cloud/x/VOICE.md (section 7) over player-facing text in the walked world.

    python3 -I -B tools/voice_lint/voice_lint.py check
    python3 -I -B tools/voice_lint/voice_lint.py shrink
    python3 -I -B tools/voice_lint/voice_lint.py report  [--out docs/cloud/x/VOICE_LINT.md]
    python3 -I -B tools/voice_lint/voice_lint.py json    [--out findings.json]
    python3 -I -B tools/voice_lint/voice_lint.py init    (rebaseline: only when scope.json or the canon list changes)

Holds a count per file and rule in tools/voice_lint/baseline.json. `check` exits 1 when a file gains findings in a
rule (each new finding is named as file:line); when a file has fewer it prints a note asking for `shrink` and exits 0
(several lanes lower the counts in parallel). `shrink` writes the lower counts and refuses to raise any.
A line holding `voice-lint: ok` is skipped (say why next to it).

Rules (VOICE.md section 7):
  V01  three or more ALL-CAPS words in one line of text (key names such as ESC, CTRL, LMB do not count).
  V02  a raw id or class name in text: a snake_case token (oath_broken_degradation), a CamelCase name of two or more
       humps (RoyalMintSim; Mc/Mac names are spared), a bracketed id ([faction:3], [omen_blood_moon]), a gap id
       (G-33) or a debug pair (seized=%d, crime_id=7).
  V03  lab units: degrees (°C/°F), Hz/kHz, "cents", element symbols in pairs (Cu-Sn, Sn/Pb).
  V04  the old money words in a sum: "cp" as a word (%d cp), pence/penny/pennies, a number or placeholder followed
       by silver/gold/crowns/coin(s)/pence/shillings/ducats/florins, "silver pieces"/"gold crowns".
  V05  names: (a) a first name shared by two living people of the valley (residents and their name pools, the
       stable's keeper, road-name givens in data/ai, the companion catalogue in game/progression/companion_party.gd);
       one finding at each person's definition; (b) every misspelling key of data/names/canon.json (or, while that
       file is absent, of scope.json `misspellings_fallback`) found in any shown text; (c) when canon.json lists
       people, a valley person whose name is not on it.
  V06  lazy plurals "(s)"/"(es)", "%d day%s" built by hand, and a hard-coded key in text ([E], [T], [F5], [Esc]).
  V07  a bark, greeting or companion pool with one line: in JSON a list of one line of text under a key or file
       naming bark/greet/companion; in .gd a `"barks": {` (or greet/greeting) block whose entries are single
       strings, a one-element array under such a key, or `var/const *BARK*/*GREET* = ["one line"]`.

What is player-facing (the heuristic):
  .gd: every string literal in a non-test file under game/ (no tests/ or tools/ folders, no test_*.gd), outside
       comments, except: lines calling push_error/push_warning/print*/assert; `&"..."` and `^"..."`; dictionary
       keys and match patterns (a literal followed by `:`); subscripts (`x["key"]`); the first argument of id
       calls (get, has, get_node, connect, emit_signal, load, set_meta, is_action_pressed ...); res:// and user://
       paths. V01-V04 and V06 plurals also need the literal to read as text: two or more words of letters with a
       space between, after format codes, {placeholders}, #symbols# and BBCode tags are taken out. An id list
       ("walk run idle") therefore never counts; a single word only counts for V05 misspellings and V06 keys.
  JSON: string values in the files scope.json includes (dialogue and quests of every theme, data/ui, data/ai,
       data/progression, the UI string tables), except under keys that are never shown (doc, notes, id, *_id,
       tags, when, schema, format ... see SKIP_KEYS). Grammar markup ({fact.x|noun}, #symbol#) is taken out first.
  Out of scope (what CT's hide list hides): the folders of every house and pillar sim listed in
       data/ui/out_of_play.json (read when the file is in the tree; ids are mapped to scripts through the realm hub
       files and _WAVE5_PILLAR_DEFS), and scope.json `exclude` (a snapshot of the same list, the six realm-house
       hub folders and the dev console).

Deliberately not caught (judged by reading instead): tone, modern words (OK, XP, NPC), km/kg/% and other units not in
section 7, all-caps used once or twice ("FIRE! FIRE!"), text assembled across several literals or lines, multi-line
GDScript arrays for V07, pools of two or three lines (VOICE wants four; V07 only counts one), people named only in
code outside the companion catalogue, and ids that are a single plain word ("guard"). A JSON line cannot carry the
pragma usefully unless the value itself holds it; fix the text or narrow scope.json instead.
"""
from __future__ import annotations

import argparse
import fnmatch
import json
import re
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[1]
BASELINE = HERE / "baseline.json"
SCOPE = HERE / "scope.json"
REPORT = ROOT / "docs" / "cloud" / "x" / "VOICE_LINT.md"
RULES = ("V01", "V02", "V03", "V04", "V05", "V06", "V07")
RULE_NAMES = {
    "V01": "three or more all-caps words",
    "V02": "raw id or class name in text",
    "V03": "lab units (°C, Hz, cents, Cu-Sn)",
    "V04": "old money words in a sum",
    "V05": "twin first names, names off the canon list",
    "V06": "(s) plurals, hard-coded keys",
    "V07": "bark/greeting/companion pool of one line",
}
ADVICE = {
    "V01": "write it in sentence case; emphasis is said in words (VOICE 3)",
    "V02": "say the thing's name in words, never its id or class (VOICE 3)",
    "V03": "say heat as warm/hot/white-hot, sound by ear, metals by name (VOICE 2)",
    "V04": "money is coppers: VoiceWords.money(n) (VOICE 4)",
    "V05": "give one of the two people another first name; spell names as data/names/canon.json (VOICE 6)",
    "V06": "VoiceWords.count(n, \"day\") for plurals; the key comes from InputBinder.get_binding_display (VOICE 3)",
    "V07": "give the pool at least four lines (VOICE 6)",
}
PRAGMA = "voice-lint: ok"
SKIP_DIRS = {".godot", "bin", ".git", "__pycache__", "tests", "tools", "build", "shipped_cache"}

# --------------------------------------------------------------------------------------------- text helpers
FMT = re.compile(r"%[-+ 0#]*\d*(?:\.\d+)?[sdifxXc%v]")
BRACES = re.compile(r"\{[^{}]*\}")
HASH_SYM = re.compile(r"#[A-Za-z_][\w.]*#")
BBCODE = re.compile(r"\[/?(?:b|i|u|s|code|center|right|left|fill|indent|url|img|font|font_size|color|bgcolor|fgcolor|"
                    r"outline_size|outline_color|wave|shake|tornado|rainbow|fade|table|cell|p|ul|ol|lb|rb|hint)"
                    r"(?:[= ][^\]]*)?\]", re.I)
WORD = re.compile(r"[A-Za-z][A-Za-z'’]*")
PLAIN = re.compile(r"[\"'(“‘]*[A-Za-z][A-Za-z'’-]*[.,;:!?)\"'”’…]*")

KEY_NAMES = {"ESC", "TAB", "CTRL", "SHIFT", "ALT", "LMB", "RMB", "MMB", "ENTER", "SPACE", "DEL", "PGUP", "PGDN"}
CAPS = re.compile(r"(?<![A-Za-z0-9_])[A-Z][A-Z'’-]*[A-Z](?![A-Za-z0-9_])")

SNAKE = re.compile(r"(?<![\w./:@$-])[a-z][a-z0-9]*(?:_[a-z0-9]+)+(?![\w/@$-])")
CAMEL = re.compile(r"(?<![\w.])([A-Z][a-z0-9]+(?:[A-Z][a-z0-9]+)+)(?![\w])")
BRACKET_ID = re.compile(r"\[[a-z][a-z0-9]*(?:[_:][a-z0-9_:+-]*)+\]")
GAP_ID = re.compile(r"\bG-\d{2,3}\b")
DEBUG_PAIR = re.compile(r"\b[a-z][a-z_]*=(?:%|\d|\{)")

UNIT = re.compile(r"°\s*[CF]\b|\b\d*\s*k?Hz\b|\bcents\b|\b(?:Cu|Sn|Pb|Zn|Fe|Ag|Au|Hg|Sb|Bi|Ni)"
                  r"(?:[-/](?:Cu|Sn|Pb|Zn|Fe|Ag|Au|Hg|Sb|Bi|Ni))+\b")

_NUM = r"(?:%[-+ 0#]*\d*[di]|\{[^{}]+\}|(?<![\w.])\d[\d,]*)"
MONEY = re.compile(r"\bcp\b|\b(?:pence|penny|pennies)\b"
                   r"|" + _NUM + r"\s*(?:silver|gold|crowns?|coins?|pence|shillings?|ducats?|florins?)\b"
                   r"|\b(?:silver|gold)\s+(?:pieces|crowns)\b", re.I)

PLURAL = re.compile(r"\((?:s|es|ies)\)|%[-+0]*\d*d\s+[a-z]{2,}%s(?![a-z])|\}\s+[a-z]{2,}\(s\)")
HARD_KEY = re.compile(r"\[(?:[A-Z]|[0-9]|F\d{1,2}|Esc|ESC|Tab|TAB|Space|SPACE|Shift|SHIFT|Ctrl|CTRL|Alt|ALT|Enter|ENTER|"
                      r"LMB|RMB|MMB|Backspace|Del|Mouse ?\d?)\]")

POOL_KEY = re.compile(r"(?:^|[._])(?:barks?|greet|greets|greetings?|companions?)(?:$|[._])", re.I)


def clean(text: str) -> str:
    """Text with format codes, {placeholders}, #symbols# and BBCode taken out."""
    t = BBCODE.sub(" ", text)
    t = BRACES.sub(" ", t)
    t = HASH_SYM.sub(" ", t)
    t = FMT.sub(" ", t)
    return t


def is_text(text: str) -> bool:
    """Two or more whitespace-separated plain words (letters only, apostrophes and end punctuation allowed)."""
    words = [w for w in clean(text).split() if PLAIN.fullmatch(w)]
    return len(words) >= 2


def check_string(s: str, misspell: dict) -> list[tuple[str, str]]:
    """(rule, snippet) for one shown string; at most one finding per rule."""
    out = []
    text = is_text(s)
    c = clean(s)
    if text:
        caps = [w for w in CAPS.findall(c) if w not in KEY_NAMES and len(re.sub(r"[^A-Z]", "", w)) >= 2]
        if len(caps) >= 3:
            out.append(("V01", " ".join(caps[:4])))
        raw = BBCODE.sub(" ", BRACES.sub(" ", HASH_SYM.sub(" ", s)))
        m = (BRACKET_ID.search(raw) or GAP_ID.search(raw) or DEBUG_PAIR.search(raw) or SNAKE.search(c))
        if m:
            out.append(("V02", m.group(0)))
        else:
            for cm in CAMEL.finditer(c):
                w = cm.group(1)
                if not re.match(r"(?:Mc|Mac|De|Di|Da|Le|La|Van|Von|O)[A-Z]", w):
                    out.append(("V02", w))
                    break
        m = UNIT.search(s)
        if m:
            out.append(("V03", m.group(0).strip()))
        m = MONEY.search(s) or MONEY.search(c)
        if m:
            out.append(("V04", m.group(0).strip()))
    for bad in misspell:
        if re.search(r"(?<![A-Za-z])" + re.escape(bad) + r"(?![A-Za-z])", s, re.I):
            out.append(("V05", bad))
            break
    m = (PLURAL.search(s) if text else None) or HARD_KEY.search(BBCODE.sub(" ", s))
    if m:
        out.append(("V06", m.group(0)))
    return out


# --------------------------------------------------------------------------------------------- GDScript
LOG_CALL = re.compile(r"\b(?:push_error|push_warning|print|printerr|prints|printt|print_debug|print_rich|assert)\s*\(")
DECL = re.compile(r"^\s*(?:class_name|extends|signal|@export_enum|@icon|@warning_ignore)\b")
ID_CALL = re.compile(r"\b(?:get|has|erase|get_node|get_node_or_null|has_node|find_child|connect|disconnect|"
                     r"emit_signal|call|call_deferred|callv|is_action_pressed|is_action_just_pressed|is_action_released|"
                     r"is_action_just_released|get_action_strength|load|preload|set_meta|get_meta|has_meta|"
                     r"add_to_group|is_in_group|has_method|has_signal|get_setting|has_setting|set_setting|"
                     r"load_json|resolve_rel|table|get_or_add|has_key|play|get_animation|has_animation|"
                     r"StringName|NodePath|get_theme_color|get_theme_constant|get_theme_font|get_theme_stylebox|"
                     r"add_theme_color_override|add_theme_constant_override|add_theme_font_size_override|"
                     r"add_theme_stylebox_override|get_theme_font_size)\s*\(\s*$")


def gd_literals(line: str, state: dict) -> list[tuple[int, int, str]]:
    """(start, end, body) of each literal on the line; `state` carries an open triple-quoted string."""
    out, i, n = [], 0, len(line)
    if state.get("triple"):
        q = state["triple"]
        end = line.find(q)
        if end < 0:
            state["buf"].append(line)
            return []
        state["buf"].append(line[:end])
        out.append((0, end + 3, "\n".join(state["buf"])))
        state["triple"], state["buf"] = None, []
        i = end + 3
    while i < n:
        ch = line[i]
        if ch == "#":
            break
        if ch in "\"'":
            if line.startswith(ch * 3, i):
                q = ch * 3
                end = line.find(q, i + 3)
                if end < 0:
                    state["triple"], state["buf"] = q, [line[i + 3:]]
                    return out
                out.append((i, end + 3, line[i + 3:end]))
                i = end + 3
                continue
            j, buf = i + 1, []
            while j < n and line[j] != ch:
                if line[j] == "\\" and j + 1 < n:
                    buf.append(line[j:j + 2])
                    j += 2
                    continue
                buf.append(line[j])
                j += 1
            out.append((i, j + 1, "".join(buf)))
            i = j + 1
            continue
        i += 1
    return out


ERR_CTX = re.compile(r"(?:\b(?:error|err|errors|warning|warnings|debug|log|reason_code|code|detail|hotkey|source|why|doc|"
                     r"notes?|\w*_notes?|\w*_doc|"
                     r"\w*_id|id|key|\w*_key|kind|tag|\w*_tag|pattern|\w*_pattern|regex|\w*_regex|\w*_PATTERN|\w*_REGEX|"
                     r"\w*_RE|\w*_ID|\w*_KEY)[\"']?\s*(?::=|[:=])\s*\[?\s*(?:[^\"'\s][^\"']*)?|"
                     r"\b(?:errs?|errors|warnings|problems|issues|bad|fails|failures|log_lines|_log|messages|notes|\w+_notes|violations)"
                     r"\.(?:append|push_back)\s*\(\s*|"
                     r"\b_?(?:err|error|fail|bad|invalid|warn|log|log_\w+|\w+_log|debug_log|dbg|trace)\s*\(\s*(?:[^()]*,\s*)?|"
                     r"\b(?:register_command|compile|hash_string|hash)\s*\(.*)$")
# functions whose strings go to a developer, a save file or a test, not the player
DEV_FUNC = re.compile(r"^_?(?:validate|check|import|restore|deserialize|parse|load|from_|cmd_|_cmd|debug|dev_|"
                      r"selftest|self_test|assert|verify|audit|dump|describe_state|status_line|console)"
                      r"|_(?:validate|errors|from_dict|from_save|import|restore|cmd|debug|console|dump)$")
FUNC_DEF = re.compile(r"^\s*(?:static\s+)?func\s+(\w+)")


def gd_shown(line: str, start: int, end: int, body: str) -> bool:
    if body.startswith(("res://", "user://", "uid://")):
        return False
    before = line[:start].rstrip()
    if ERR_CTX.search(line[:start]):
        return False
    after = line[end:].lstrip()
    if before.endswith(("&", "^")):
        return False
    if after.startswith(":") and not after.startswith(":="):
        return False
    if before.endswith("[") and after.startswith("]") and re.search(r"[\w)\]]\s*\[$", before):
        return False
    if ID_CALL.search(before):
        return False
    return True


_PK = r"(?:barks|greet|greetings?|\w+_barks|\w+_greetings?|barks?_\w+|greet(?:ings?)?_\w+)"  # not "willow_bark"
POOL_BLOCK = re.compile(r"^(\s*)\"(" + _PK + r")\"\s*:\s*\{\s*$", re.I)
POOL_ENTRY_STR = re.compile(r"^\s*\"\w+\"\s*:\s*\"([^\"]*)\"\s*,?\s*(?:#.*)?$")
POOL_ONE_ARR = re.compile(r"\"(" + _PK + r")\"\s*:\s*\[\s*\"([^\"]*)\"\s*,?\s*\]", re.I)
POOL_VAR_ONE = re.compile(r"^\s*(?:const|var)\s+(" + _PK + r")\s*(?::[^=]*)?:?=\s*\[\s*\"([^\"]*)\"\s*,?\s*\]", re.I)


def scan_gd(text: str, misspell: dict) -> list[tuple[int, str, str]]:
    hits = []
    state: dict = {}
    block_indent = None
    dev_func = False
    skip_depth = 0
    for n, raw in enumerate(text.splitlines(), 1):
        in_triple = bool(state.get("triple"))
        fm = FUNC_DEF.match(raw) if not in_triple else None
        if fm:
            dev_func = bool(DEV_FUNC.search(fm.group(1)))
        elif not in_triple and raw[:1] not in ("", " ", "\t", "#") and not raw.startswith(("@", "func")):
            dev_func = False
        lits = gd_literals(raw, state)
        if PRAGMA in raw:
            block_indent = None if block_indent is not None and _indent(raw) <= block_indent else block_indent
            continue
        stripped = raw.strip()
        # V07 in code
        if block_indent is not None:
            if stripped and _indent(raw) <= block_indent and not stripped.startswith("#"):
                block_indent = None
            else:
                m = POOL_ENTRY_STR.match(raw)
                if m and is_text(m.group(1)):
                    hits.append((n, "V07", stripped[:60]))
        m = POOL_BLOCK.match(raw)
        if m:
            block_indent = _indent(raw)
        m = POOL_ONE_ARR.search(raw) or POOL_VAR_ONE.match(raw)
        if m and is_text(m.group(2)):
            hits.append((n, "V07", m.group(1)))
        code = _blank(raw, lits)
        depth = code.count("(") + code.count("[") - code.count(")") - code.count("]")
        if skip_depth > 0:
            skip_depth = max(0, skip_depth + depth)
            continue
        if dev_func or (not in_triple and (LOG_CALL.search(code) or DECL.match(raw))):
            if depth > 0 and not dev_func:
                skip_depth = depth
            continue
        if depth > 0 and SKIP_CALL_OPEN.search(code):
            skip_depth = depth
            continue
        seen = set()
        for start, end, body in lits:
            if not in_triple and not gd_shown(raw, start, end, body):
                continue
            if re.search(r"shader_type|uniform |;\s*(?:\n|\\n)|\{\s*(?:\n|\\n)|^\s*(?:func|var|extends)\s", body, re.M):
                continue  # a triple-quoted block of code (a shader, a script), not text
            for rule, snip in check_string(body, misspell):
                if rule in seen:
                    continue
                seen.add(rule)
                hits.append((n, rule, snip))
    return hits


SKIP_CALL_OPEN = re.compile(r"\b(?:register_command|errs?\.append|errors\.append|warnings\.append|_?err|_?fail)\s*\(\s*$"
                            r"|\b(?:error|errors|err)\b[\"']?\s*(?::=|[:=])\s*[\[(]?\s*$")


def _blank(line: str, lits: list) -> str:
    """The line's code with literal bodies blanked and the comment cut."""
    out, last = [], 0
    for start, end, _ in lits:
        out.append(line[last:start])
        out.append('""')
        last = end
    rest = line[last:]
    out.append(rest.split("#")[0] if lits or "#" in rest else rest)
    return "".join(out)


def _indent(line: str) -> int:
    return len(line) - len(line.lstrip(" \t"))


# --------------------------------------------------------------------------------------------- JSON
class _JP:
    """A small JSON parser that keeps the line of every value: nodes are (kind, value, line)."""

    def __init__(self, s: str):
        self.s, self.i, self.line = s, 0, 1

    def ws(self):
        s, i = self.s, self.i
        while i < len(s) and s[i] in " \t\r\n":
            if s[i] == "\n":
                self.line += 1
            i += 1
        self.i = i

    def value(self):
        self.ws()
        ch, line = self.s[self.i], self.line
        if ch == "{":
            self.i += 1
            items = []
            self.ws()
            if self.s[self.i] == "}":
                self.i += 1
                return ("obj", items, line)
            while True:
                self.ws()
                k = self.string()
                self.ws()
                self.i += 1  # :
                items.append((k, self.value()))
                self.ws()
                c = self.s[self.i]
                self.i += 1
                if c == "}":
                    return ("obj", items, line)
        if ch == "[":
            self.i += 1
            items = []
            self.ws()
            if self.s[self.i] == "]":
                self.i += 1
                return ("list", items, line)
            while True:
                items.append(self.value())
                self.ws()
                c = self.s[self.i]
                self.i += 1
                if c == "]":
                    return ("list", items, line)
        if ch == '"':
            return ("str", self.string(), line)
        m = re.compile(r"-?\d+(?:\.\d+)?(?:[eE][-+]?\d+)?|true|false|null").match(self.s, self.i)
        if not m:
            raise ValueError(f"bad JSON at line {self.line}")
        self.i = m.end()
        return ("lit", m.group(0), line)

    def string(self) -> str:
        m = re.compile(r'"((?:[^"\\]|\\.)*)"', re.S).match(self.s, self.i)
        if not m:
            raise ValueError(f"bad JSON string at line {self.line}")
        self.i = m.end()
        self.line += m.group(0).count("\n")
        return json.loads(m.group(0))


SKIP_KEYS = {"doc", "docs", "notes", "note", "comment", "comments", "id", "ids", "schema", "format", "key", "keys",
             "tags", "when", "unless", "requires", "require", "if", "cond", "condition", "conditions", "match",
             "pattern", "regex", "expr", "script", "scene", "path", "icon", "prop", "sfx", "anim", "theme", "area",
             "version", "source", "sources", "see", "owner", "lane", "todo", "kind", "role", "zone", "activity",
             "state", "spec_samples", "name_pool_doc", "symbol", "symbols_doc", "_comment", "$comment"}


def _skip_key(k: str) -> bool:
    lk = k.lower()
    return lk in SKIP_KEYS or "doc" in lk or "note" in lk or lk in ("why", "error", "errors") or lk.endswith(("_source", "_why")) or lk.endswith(("_id", "_ids", "_doc", "_docs", "_key", "_keys", "_notes", "_path"))


def _item_text(node) -> str | None:
    kind, val, _ = node
    if kind == "str":
        return val
    if kind == "obj":
        for k, v in val:
            if k in ("t", "text", "line") and v[0] == "str":
                return v[1]
    return None


def scan_json(text: str, misspell: dict, fname: str = "", pool_file: bool = False) -> list[tuple[int, str, str]]:
    hits = []
    lines = text.splitlines()
    try:
        root = _JP(text).value()
    except (ValueError, IndexError):
        return hits

    def pragma(line: int) -> bool:
        return 0 < line <= len(lines) and PRAGMA in lines[line - 1]

    def walk(node, path: tuple):
        kind, val, line = node
        if kind == "str":
            if pragma(line) or val.startswith(("res://", "user://")):
                return
            seen = set()
            for rule, snip in check_string(val, misspell):
                if rule not in seen:
                    seen.add(rule)
                    hits.append((line, rule, snip))
        elif kind == "obj":
            for k, v in val:
                if _skip_key(k):
                    continue
                walk(v, path + (k,))
        elif kind == "list":
            if len(val) == 1 and (pool_file or any(POOL_KEY.search(p) for p in path)) and not pragma(line):
                t = _item_text(val[0])
                if t is not None and is_text(t):
                    hits.append((line, "V07", ".".join(path[-2:])[:60]))
            for v in val:
                walk(v, path)

    walk(root, ())
    return hits


# --------------------------------------------------------------------------------------------- people (V05)
TITLES = {"ser", "sir", "lady", "lord", "dame", "sister", "brother", "father", "mother", "old", "young", "captain",
          "sergeant", "warden", "clerk", "matron", "mastersmith", "master", "mistress", "factor", "broker",
          "caravaner", "watchman", "goodwife", "goodman", "saint", "elder", "reeve", "mayor", "magistrate", "priest",
          "the"}


def first_name(full: str) -> str | None:
    toks = [t for t in re.split(r"\s+", full.strip()) if t]
    while toks and toks[0].lower().strip(".,") in TITLES:
        toks = toks[1:]
    if not toks or not re.match(r"[A-Z][a-z'’-]+$", toks[0]):
        return None
    return toks[0]


def person_key(full: str) -> str:
    """Name without titles and without an 'of X'/'the X' tail: 'Ser Aldric of Belorgard' and 'Ser Aldric' are one."""
    toks = [t for t in re.split(r"\s+", full.strip()) if t]
    while toks and toks[0].lower().strip(".,") in TITLES:
        toks = toks[1:]
    out = []
    for t in toks:
        if t.lower() in ("of", "the"):
            break
        out.append(t)
    return " ".join(out).lower()


def people(root: Path, scope: dict) -> list[tuple[str, int, str]]:
    """(rel, line, full name) for each living person of the valley named in the sources scope.json lists."""
    out = []
    for src in scope.get("people", []):
        rel, how = src["file"], src["how"]
        p = root / rel
        if not p.is_file():
            continue
        text = p.read_text(encoding="utf-8", errors="replace")
        if how == "json":
            try:
                node = _JP(text).value()
            except (ValueError, IndexError):
                continue
            _people_json(node, rel, out, ())
        elif how == "gd_catalog":
            lines = text.splitlines()
            for i, ln in enumerate(lines):
                m = re.match(r'^\s*"name"\s*:\s*"([^"]+)"', ln)
                if m and any('"companion_id"' in x for x in lines[max(0, i - 4):i]) and PRAGMA not in ln:
                    out.append((rel, i + 1, m.group(1)))
    return out


def _people_json(node, rel, out, path):
    kind, val, line = node
    if kind == "obj":
        keys = {k: v for k, v in val}
        sp = keys.get("speaker")
        if sp and sp[0] == "str" and sp[1] not in ("You",):
            out.append((rel, sp[2], sp[1]))
        for k, v in val:
            if k in ("name_pool",) and v[0] == "list":
                for it in v[1]:
                    if it[0] == "str":
                        out.append((rel, it[2], it[1], True))
            elif k == "given" and path and path[-1].endswith("names") and v[0] == "list":
                for it in v[1]:
                    if it[0] == "str":
                        out.append((rel, it[2], it[1], True))
            else:
                _people_json(v, rel, out, path + (k,))
    elif kind == "list":
        for v in val:
            _people_json(v, rel, out, path)


def people_hits(root: Path, scope: dict, canon: dict | None) -> dict:
    """{rel: [(line, 'V05', snippet)]} for twins and (with canon people) names not on the canon list."""
    ps = people(root, scope)
    by_first: dict[str, dict[str, list]] = {}
    for rel, line, full, *_ in ps:
        fn = first_name(full)
        if fn:
            by_first.setdefault(fn.lower(), {}).setdefault(person_key(full), []).append((rel, line, full))
    res: dict[str, list] = {}
    for fn, persons in by_first.items():
        if len(persons) < 2:
            continue
        names = sorted({sites[0][2] for sites in persons.values()})
        for sites in persons.values():
            for rel, line, full in sites:
                others = [x for x in names if x != full][:3]
                res.setdefault(rel, []).append((line, "V05", f"twin {fn.title()}: {full} / {', '.join(others)}"))
    canon_people = set()
    for item in (canon or {}).get("people", []) or []:
        nm = item if isinstance(item, str) else (item.get("name") if isinstance(item, dict) else None)
        if nm:
            canon_people.add(person_key(nm))
    if canon_people:
        # Drawn name pools (name_pool, *names.given) are not hand-written people: canon lists only those; the pools are
        # still in the twin check above and in test_voice_names VN3-VN6.
        for rel, line, full, *pooled in ps:
            if pooled and pooled[0]:
                continue
            if person_key(full) not in canon_people and first_name(full):
                res.setdefault(rel, []).append((line, "V05", f"not on canon: {full}"))
    return res


# --------------------------------------------------------------------------------------------- scope
def load_scope(path: Path = SCOPE) -> dict:
    return json.loads(path.read_text(encoding="utf-8"))


def load_canon(root: Path) -> dict | None:
    p = root / "data" / "names" / "canon.json"
    if not p.is_file():
        return None
    try:
        return json.loads(p.read_text(encoding="utf-8"))
    except ValueError:
        return None


def misspellings(scope: dict, canon: dict | None) -> dict:
    if canon and isinstance(canon.get("misspellings"), dict):
        return dict(canon["misspellings"])
    return dict(scope.get("misspellings_fallback", {}))


def hidden_by_ct(root: Path) -> list[str]:
    """Folders (or files) of the house and pillar sims data/ui/out_of_play.json hides, when the file is here."""
    p = root / "data" / "ui" / "out_of_play.json"
    if not p.is_file():
        return []
    try:
        oop = json.loads(p.read_text(encoding="utf-8"))
    except ValueError:
        return []
    scripts: dict[tuple[str, str], str] = {}
    for hub in sorted((root / "game" / "world").glob("*/*_hub.gd")):
        for m in re.finditer(r'"(\w+)"\s*:\s*"res://([^"]+_sim\.gd)"', hub.read_text(encoding="utf-8", errors="replace")):
            scripts.setdefault(("house", m.group(1)), m.group(2))
    orch = root / "game" / "ui" / "world_hud_orchestrator.gd"
    if orch.is_file():
        for m in re.finditer(r'\{"id":\s*"(\w+)"[^}]*?"script":\s*"res://([^"]+)"', orch.read_text(encoding="utf-8", errors="replace")):
            scripts.setdefault(("pillar", m.group(1)), m.group(2))
    out = set()
    for kind, key in (("house", "house_sims"), ("pillar", "pillar_sims")):
        for sid in (oop.get(key) or {}):
            s = scripts.get((kind, sid))
            if not s:
                continue
            f = root / "game" / s
            folder = f.parent
            others = [x for x in folder.glob("*.gd") if x.name != f.name and not x.name.endswith("_voxel_builder.gd")]
            out.add(("game/" + s) if others else folder.relative_to(root).as_posix())
    return sorted(out)


def _match(rel: str, pats: list[str]) -> bool:
    for p in pats:
        p = p.rstrip("/")
        if fnmatch.fnmatch(rel, p) or rel.startswith(p + "/"):
            return True
    return False


def is_test(rel: str) -> bool:
    return rel.rsplit("/", 1)[-1].startswith("test_")


def iter_files(root: Path, scope: dict) -> list[str]:
    excl = list(scope.get("exclude", [])) + hidden_by_ct(root)
    out = set()
    for pat in scope.get("include_gd", []):
        for f in root.glob(pat):
            if not f.is_file() or f.suffix != ".gd":
                continue
            rel = f.relative_to(root).as_posix()
            if SKIP_DIRS.intersection(f.relative_to(root).parts[:-1]) or is_test(rel) or _match(rel, excl):
                continue
            out.add(rel)
    for pat in scope.get("include_json", []):
        for f in root.glob(pat):
            if not f.is_file() or f.suffix != ".json":
                continue
            rel = f.relative_to(root).as_posix()
            if SKIP_DIRS.intersection(f.relative_to(root).parts[:-1]) or _match(rel, excl):
                continue
            out.add(rel)
    return sorted(out)


def scan(root: Path = ROOT, scope: dict | None = None) -> dict:
    """{rel: [(line, rule, snippet)]}"""
    scope = scope if scope is not None else load_scope()
    canon = load_canon(root)
    miss = misspellings(scope, canon)
    pool_files = scope.get("pool_files", [])
    found: dict[str, list] = {}
    for rel in iter_files(root, scope):
        text = (root / rel).read_text(encoding="utf-8", errors="replace")
        if rel.endswith(".gd"):
            hits = scan_gd(text, miss)
        else:
            hits = scan_json(text, miss, rel, _match(rel, pool_files))
        if hits:
            found[rel] = hits
    for rel, hits in people_hits(root, scope, canon).items():
        found.setdefault(rel, []).extend(hits)
    for rel in found:
        found[rel].sort()
    return found


# --------------------------------------------------------------------------------------------- baseline
def counts(found: dict) -> dict:
    res = {}
    for rel, hits in found.items():
        c: dict[str, int] = {}
        for _, r, _ in hits:
            c[r] = c.get(r, 0) + 1
        res[rel] = c
    return res


def snip_counts(found: dict) -> dict:
    res = {}
    for rel, hits in found.items():
        c: dict[str, int] = {}
        for _, r, s in hits:
            k = f"{r}:{s}"
            c[k] = c.get(k, 0) + 1
        res[rel] = c
    return res


def total(c: dict) -> int:
    return sum(sum(v.values()) for v in c.values())


def by_rule(c: dict) -> dict:
    out = {r: 0 for r in RULES}
    for v in c.values():
        for r, n in v.items():
            out[r] += n
    return out


def compare(now: dict, base: dict):
    grew, shrank = [], []
    for rel in sorted(set(now) | set(base)):
        for r in RULES:
            n, b = now.get(rel, {}).get(r, 0), base.get(rel, {}).get(r, 0)
            if n > b:
                grew.append((rel, r, b, n))
            elif n < b:
                shrank.append((rel, r, b, n))
    return grew, shrank


def write_baseline(path: Path, found: dict) -> None:
    now = counts(found)
    snips = snip_counts(found)
    head = {"doc": "voice_lint baseline (tools/voice_lint/voice_lint.py): findings per file and rule. It can only go "
                   "down: run `shrink` after a fix. Written by the tool; do not edit by hand.",
            "total": total(now), "by_rule": by_rule(now)}
    L = ["{"]
    for k, v in head.items():
        L.append(f"  {json.dumps(k)}: {json.dumps(v, sort_keys=True, ensure_ascii=False)},")
    L.append('  "files": {')
    L.append(",\n".join(f"    {json.dumps(rel)}: {json.dumps(now[rel], sort_keys=True)}" for rel in sorted(now)))
    L.append("  },")
    L.append('  "snippets": {')
    L.append(",\n".join(f"    {json.dumps(rel)}: {json.dumps(snips[rel], sort_keys=True, ensure_ascii=False)}"
                        for rel in sorted(snips)))
    L.append("  }")
    L.append("}")
    path.write_text("\n".join(L) + "\n", encoding="utf-8", newline="\n")


def new_lines(found: dict, grew: list, base_snips: dict) -> list[str]:
    out = []
    for rel, r, b, n in grew:
        hits = [h for h in found.get(rel, []) if h[1] == r]
        now_k: dict[str, int] = {}
        for h in hits:
            now_k[f"{r}:{h[2]}"] = now_k.get(f"{r}:{h[2]}", 0) + 1
        old = base_snips.get(rel, {})
        new_keys = {k for k, c in now_k.items() if c > old.get(k, 0)}
        shown = [h for h in hits if f"{r}:{h[2]}" in new_keys] or hits
        for ln, _, snip in shown[:20]:
            out.append(f"ERROR   {r} {rel}:{ln}: {RULE_NAMES[r]} `{snip}` ({n} in this file, baseline {b}). "
                       f"{ADVICE[r]}. A false positive: end the line with `# {PRAGMA} (<reason>)`")
        if len(shown) > 20:
            out.append(f"ERROR   {r} {rel}: ... and {len(shown) - 20} more")
    return out


# --------------------------------------------------------------------------------------------- report
def report_md(found: dict, base_total: int | None = None) -> str:
    c = counts(found)
    br = by_rule(c)
    tot = total(c)
    L = ["# Voice lint findings", "",
         "Generated by `python3 -I -B tools/voice_lint/voice_lint.py report`. Do not edit by hand. The rules are "
         "`docs/cloud/x/VOICE.md` section 7; the scope and what is deliberately not caught are in the tool's "
         "docstring and `tools/voice_lint/scope.json`.", "",
         f"{tot} findings in {len(c)} files."
         + (f" Baseline: {base_total}." if base_total is not None else ""), "",
         "## By rule", "", "| Rule | What | Findings | Files |", "|---|---|---|---|"]
    for r in RULES:
        nf = sum(1 for v in c.values() if v.get(r))
        L.append(f"| {r} | {RULE_NAMES[r]} | {br[r]} | {nf} |")
    L += ["", "## Top files", "", "| File | " + " | ".join(RULES) + " | Total |", "|---|" + "---|" * (len(RULES) + 1)]
    for rel, v in sorted(c.items(), key=lambda kv: (-sum(kv[1].values()), kv[0]))[:40]:
        L.append(f"| `{rel}` | " + " | ".join(str(v.get(r, 0)) for r in RULES) + f" | {sum(v.values())} |")
    L += ["", "## Top files per rule", ""]
    for r in RULES:
        rows = sorted(((v.get(r, 0), rel) for rel, v in c.items() if v.get(r)), key=lambda x: (-x[0], x[1]))[:8]
        if not rows:
            continue
        L.append(f"- **{r}** ({RULE_NAMES[r]}): " + ", ".join(f"`{rel}` {n}" for n, rel in rows))
    L += ["", "## V05 and V07 in full", "", "| File | Line | Rule | Finding |", "|---|---|---|---|"]
    for rel in sorted(found):
        for ln, r, s in found[rel]:
            if r in ("V05", "V07"):
                L.append(f"| `{rel}` | {ln} | {r} | {s.replace('|', '/')} |")
    L.append("")
    return "\n".join(L)


def main(argv=None) -> int:
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    ap.add_argument("--root", type=Path, default=ROOT)
    ap.add_argument("--baseline", type=Path, default=BASELINE)
    ap.add_argument("--scope", type=Path, default=SCOPE)
    sub = ap.add_subparsers(dest="cmd", required=True)
    sub.add_parser("check")
    sub.add_parser("shrink")
    sub.add_parser("init", help="write today's counts as the baseline (only when scope.json or canon.json changes)")
    r = sub.add_parser("report")
    r.add_argument("--out", type=Path, default=REPORT)
    j = sub.add_parser("json")
    j.add_argument("--out", type=Path)
    args = ap.parse_args(argv)
    scope = load_scope(args.scope)
    found = scan(args.root, scope)
    base = {}
    if args.baseline.is_file():
        base = json.loads(args.baseline.read_text(encoding="utf-8"))
    if args.cmd == "report":
        text = report_md(found, base.get("total"))
        args.out.parent.mkdir(parents=True, exist_ok=True)
        args.out.write_text(text, encoding="utf-8", newline="\n")
        print(f"wrote {args.out}: {total(counts(found))} findings")
        return 0
    if args.cmd == "json":
        text = json.dumps({rel: [list(h) for h in hits] for rel, hits in found.items()}, indent=1,
                          ensure_ascii=False) + "\n"
        if args.out:
            args.out.write_text(text, encoding="utf-8", newline="\n")
        else:
            sys.stdout.write(text)
        return 0
    now = counts(found)
    grew, shrank = compare(now, base.get("files", {}))
    if args.cmd == "init":
        write_baseline(args.baseline, found)
        print(f"baseline now {total(now)} findings in {len(now)} files")
        return 0
    errs = new_lines(found, grew, base.get("snippets", {}))
    for e in errs:
        print(e)
    if args.cmd == "shrink":
        if grew:
            print("refusing to shrink: fix the errors above first (or mark a false positive with the pragma)")
            return 1
        write_baseline(args.baseline, found)
        print(f"baseline now {total(now)} findings in {len(now)} files")
        return 0
    for rel, r, b, n in shrank:
        print(f"NOTE    {r} {rel}: {n} findings, baseline {b}. Good: run `python3 -I -B tools/voice_lint/voice_lint.py "
              f"shrink` and commit tools/voice_lint/baseline.json so the count cannot come back")
    br = by_rule(now)
    print(f"{len(grew)} errors (files that gained findings), {len(shrank)} notes (fewer: shrink); "
          f"{total(now)} findings in {len(now)} files (baseline {base.get('total', 0)}); "
          + ", ".join(f"{r} {br[r]}" for r in RULES))
    return 1 if grew else 0


if __name__ == "__main__":
    sys.exit(main())
