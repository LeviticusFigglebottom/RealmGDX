#!/usr/bin/env python3
"""literal_lint: words a player reads that stand as literals in code instead of in a string table (A79, cloud T).

Every word on screen belongs in game/ui/strings/en_ui.json (read with ScreenWords.w / UiPanelModel.t), or in a data
file. This lint counts the literals that still do not, per file, against tools/l10n_lint/literal_baseline.json. The
count of a file can only fall.

What counts (a string literal in game/**/*.gd outside tests, tools and the captures):
  sink    in the statement that sets a text a player sees: .text / .tooltip_text / .placeholder_text / .title /
          .dialog_text =, add_item(, set_tab_title(, set_item_text(, or a call that shows a line (toast, notice, prompt,
          caption, banner, hint in the name of the function called)
  words   anywhere else in game/ui, game/scenes and game/dialogue/ui, when it reads as words: two words or more, one word with a
          capital, or a word beside a number or name set in ("%d markers")
What does not: a literal with no word of two letters; a dictionary's key, a comparison's side, a list asked with `in`, a match's arm; ids with a
number set into them, messages that name a variable, the
cause a call gives for its refusal (`"ok": false, "error": ...`); names of nodes, metas and files; the body of a function of the developers' console (_cmd_*, _inspect_*); log lines (print, push_error, assert, LoadTrace ...); a table's key; a line that carries
`# l10n: ok (<reason>)`, or a statement whose first line does.

  python3 -I -B tools/l10n_lint/literal_lint.py check             exit 1 when a file has more than its baseline (L401),
                                                                  or fewer (L402: run shrink)
  python3 -I -B tools/l10n_lint/literal_lint.py report [FILE..]   what is left, by file (with FILE: line by line)
  python3 -I -B tools/l10n_lint/literal_lint.py shrink            lower the baseline to today's counts; never raises one
"""
from __future__ import annotations

import argparse
import json
import os
import re
import sys

BASELINE = "tools/l10n_lint/literal_baseline.json"
SKIP_DIRS = {".godot", "tests", "tools", "bin", "addons", "__pycache__"}
SKIP_FILES = {
    "game/ui/dev_console.gd",               # the developers' console, never on a player's screen
    "game/ui/strings/ui_strings.gd",        # the table's own reader: its texts are load errors
    "game/ui/l10n_runtime_bridge.gd",       # its texts are the layout audit's findings
    "game/scenes/release_flow_probe.gd",    # a test driver
}
WORD_SCOPES = ("game/ui/", "game/scenes/", "game/dialogue/ui/")
SINK_SET = re.compile(r"(?:\b(?:text|tooltip_text|placeholder_text|dialog_text|title|tab_title)\s*\+?=(?!=)\s*)")
SINK_CALL = re.compile(r"\b(?:add_item|set_tab_title|set_item_text|set_text|\w*(?:toast|notice|prompt|caption|banner|hint)\w*)\($", re.I)
QUIET_CALL = re.compile(r"(?:\b(?:print\w*|push_error|push_warning|assert|printerr|fail|get_node\w*|find_child\w*|has_node|add_user_signal|has_method|connect|"
                        r"emit_signal|has_signal|set_meta|get_meta|has_meta|remove_meta|is_in_group|add_to_group|load|preload|load_json|load_font|create_from_string|compile|"
                        r"begins_with|ends_with|contains|containsn|find|rfind|findn|split|get_slice|get_slice_count|trim_prefix|trim_suffix|has|erase|keys_with_prefix|_gate|_ok|_check|log\w*|_log\w*|_?lap|"
                        r"has_theme_\w+|get_theme_\w+|add_theme_\w+|has_action|get_child|NodePath|StringName|is_class|get_nodes_in_group|w|wp|raw|t|tp|tr_key|tr_plural|"
                        r"get_environment|has_environment|set_state|add_state|play|has_feature|Color|html|color|from_string|match|matchn|repl)|LoadTrace\.\w+|\bRealmRng\.\w+|(?:FileAccess|DirAccess|DataRoot|DataPacks|OS|InputMap|Input|Engine|ClassDB|ProjectSettings|TranslationServer|RenderingServer)\.\w+)\($")
NAME_SET = re.compile(r"\b(?:name|theme_type_variation|format|schema|script|bus|animation)\s*:?=\s*&?$")
OK_MARK = re.compile(r"#\s*l10n: ok \(.{8,}\)")
DEV_WORDS = re.compile(r"\b[a-z]+(?:_[a-z0-9]+)+\b(?!\])|\b[A-Za-z]+\.[a-z]\w*\(|\(\?[:<=!]")
ARM = re.compile(r'\s*(?:"[^"\n]*"|\w+)(?:\s*,\s*(?:"[^"\n]*"|\w+))*\s*:(?!=)')
LOG_STMT = re.compile(r"\s*(?:print\w*|push_error|push_warning|printerr|assert|(?:\w+\.)?register_(?:command|subsystem)|_arrival_note)\(")
# A command of the developers' console, and what it prints: the function's whole body.
DEV_FUNC = re.compile(r"^(?:static )?func _(?:cmd|inspect|register_dev|register_console|setup_dev|bind_dev)\w*\(.*?(?=^(?:static )?func |\Z)", re.M | re.S)
TYPES = {"Button", "Label", "Panel", "Control", "Window", "Theme", "Node"}   # theme types and classes, never shown


def tokens(src: str):
    """[(kind, start, end, value)] of a GDScript text; kinds: str, sname (&"" and ^""), num/ident (word), op, nl, com."""
    out, i, n = [], 0, len(src)
    while i < n:
        c = src[i]
        if c == "#":
            j = src.find("\n", i)
            j = n if j < 0 else j
            out.append(("com", i, j, src[i:j]))
            i = j
        elif c == "\n":
            out.append(("nl", i, i + 1, c))
            i += 1
        elif c.isspace():
            i += 1
        elif c in "\"'" or (c in "&^$%r" and i + 1 < n and src[i + 1] in "\"'" and (c != "%" or not out or out[-1][0] == "op" and out[-1][3] not in ")]")):
            kind = "str" if c in "\"'r" else "sname"
            q = i if c in "\"'" else i + 1
            raw = c == "r"
            d = src[q]
            if src.startswith(d * 3, q):
                j = src.find(d * 3, q + 3)
                j = n if j < 0 else j + 3
                val = src[q + 3:j - 3]
            else:
                j = q + 1
                while j < n and src[j] != d:
                    j += 1 if raw or src[j] != "\\" else 2
                j += 1
                val = src[q + 1:j - 1]
            out.append((kind, i, j, val))
            i = j
        elif c.isalnum() or c == "_":
            j = i
            while j < n and (src[j].isalnum() or src[j] == "_"):
                j += 1
            out.append(("word", i, j, src[i:j]))
            i = j
        else:
            two = src[i:i + 2]
            k = 2 if two in ("==", "!=", ":=", "->", "+=", "&&", "||", ">=", "<=", "-=", "*=", "/=", "%=") else 1
            out.append(("op", i, i + k, src[i:i + k]))
            i += k
    return out


def reads_as_words(v: str) -> bool:
    if (not re.search(r"\s", v) and (re.search(r"[._:/|]\S", v) or re.fullmatch(r"[A-Z][a-z0-9]+(?:[A-Z][a-z0-9]*)+", v))) or DEV_WORDS.search(v):
        return False      # an id with a number set into it, or a message that names a variable or a function
    s = re.sub(r"\[@\w+\]|%[-+0-9.]*[sdfxX%]|\{[a-z0-9_]+\}|\[/?[a-z_]+[^\]]*\]|\\[ntr]", " ", v).strip()
    if not s or "://" in s or "::" in s or re.search(r"[\\/^$*]\w|\(\?|\\\\", s) and " " not in s:
        return False
    if re.search(r"%[-+0-9.]*[sdf]", v) and re.search(r"\s", v) and re.fullmatch(r"[a-z']{3,}[.!?]?", s):
        return True       # "%d markers", "%s held"
    if re.fullmatch(r"[\w./\-:#@,+=|&<>]*[_./#=][\w./\-:#@,+=|&<>]*", s) or re.fullmatch(r"[a-z0-9\-,;:|]+", s) or re.fullmatch(r"[A-Z0-9_\-]{1,3}", s):
        return False
    if s in TYPES or re.fullmatch(r"(?:[A-Z][a-z0-9]+){2,}[A-Z]?\d*", s):   # NodeName
        return False
    words = re.findall(r"[A-Za-z][A-Za-z']+", s)
    if not words:
        return False
    return len(words) >= 2 or s[0].isupper() or words[0][0].isupper()


def findings(rel: str, src: str) -> list:
    """[(line, value, start, end)] of the literals of one file a player would read."""
    toks = tokens(src)
    ok_at = {src.count("\n", 0, t[1]) for t in toks if t[0] == "com" and OK_MARK.search(t[3])}
    code = [t for t in toks if t[0] != "com"]
    out, stack = [], []
    stmt = 0          # the start of the statement we are in (its text up to here says what it is for)
    quiet = []        # per open bracket: is it a call that shows nothing
    sinkc = []        # per open bracket: is it a call that shows a line
    in_ui = rel.startswith(WORD_SCOPES)
    dev = [(m.start(), m.end()) for m in DEV_FUNC.finditer(src)]
    for i, (k, a, b, v) in enumerate(code):
        if k == "nl":
            if not stack:
                stmt = b
            continue
        if k == "op" and v in "([{":
            head = src[max(stmt, a - 60):a + 1]
            quiet.append(bool(v == "(" and QUIET_CALL.search(head) or v == "[" and re.search(r"\bin\s*\[$", head) and not re.match(r"\s*for\b", head)))
            sinkc.append(bool(v == "(" and SINK_CALL.search(head)))
            stack.append(v)
            continue
        if k == "op" and v in ")]}":
            if stack:
                stack.pop()
                quiet.pop()
                sinkc.pop()
            continue
        if k == "op" and v == ";" and not stack:
            stmt = b
        if k != "str" or not reads_as_words(v) or any(x <= a < y for x, y in dev):
            continue
        head = src[stmt:a]
        nxt = next((t for t in code[i + 1:] if t[0] != "nl"), ("", 0, 0, ""))
        prv = next((t for t in reversed(code[:i]) if t[0] != "nl"), ("", 0, 0, ""))
        if prv[3] == "(" and re.search(r"\bcall(?:v|_deferred)?\(\s*$", head):
            continue      # the name of the method called
        if (stack and quiet[-1] and not sinkc[-1]) or NAME_SET.search(head) or head.lstrip().startswith(("class_name", "@", "extends", "signal")):
            continue
        if not stack and ARM.match(src[stmt:src.find("\n", a) if src.find("\n", a) > 0 else len(src)]):
            continue      # one of several strings of a match's arm
        if prv[3] == ":" and re.search(r'"error"\s*:\s*$', head) and re.search(r'"ok"\s*:\s*false', head):
            continue      # why a call was refused: for the caller and the log
        if nxt[3] == ":" and (not stack or stack[-1] == "{") or prv[3] in ("==", "!=", "in") or nxt[3] in ("==", "!=", "in"):
            continue      # a key, a match's arm, a comparison
        if stack and stack[-1] == "[" and prv[3] == "[" and nxt[3] == "]":
            c0 = src[max(0, prv[1] - 1)]
            if c0.isalnum() or c0 in "_)]":
                continue  # an index: rec["Name"]
        if LOG_STMT.match(head):
            continue      # a log line, or a command of the developers' console
        sink = bool(SINK_SET.search(head)) or any(sinkc)
        if not sink and not in_ui:
            continue
        ln = src.count("\n", 0, a)
        if ln in ok_at or src.count("\n", 0, stmt + len(src[stmt:]) - len(src[stmt:].lstrip())) in ok_at:
            continue      # the mark stands on this line, or on the first line of the statement (a whole table)
        out.append((ln + 1, v, a, b))
    return out


def scan(root: str, only: tuple = ()) -> dict:
    """{file: findings} of game/ (or of the files named)."""
    out = {}
    for dp, dns, fns in os.walk(os.path.join(root, "game")):
        dns[:] = sorted(d for d in dns if d not in SKIP_DIRS)
        for fn in sorted(fns):
            if not fn.endswith(".gd") or fn.startswith(("test_", "capture_")):
                continue
            p = os.path.join(dp, fn)
            rel = os.path.relpath(p, root).replace(os.sep, "/")
            if rel in SKIP_FILES or (only and rel not in only):
                continue
            f = findings(rel, open(p, encoding="utf-8").read())
            if f:
                out[rel] = f
    return out


def main(argv=None) -> int:
    ap = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    ap.add_argument("cmd", choices=("check", "report", "shrink"))
    ap.add_argument("files", nargs="*")
    ap.add_argument("--root", default=os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "..")))
    a = ap.parse_args(argv)
    found = scan(a.root, tuple(a.files))
    total = sum(len(v) for v in found.values())
    bp = os.path.join(a.root, BASELINE)
    if a.cmd == "report":
        for rel, f in sorted(found.items(), key=lambda kv: -len(kv[1])):
            if a.files and rel not in a.files:
                continue
            print(f"{len(f):5} {rel}")
            for ln, v, *_ in f if a.files else []:
                print(f"      {ln}: {v[:150]!r}")
        print(f"literal_lint: {total} literals in {len(found)} files")
        return 0
    base = json.load(open(bp, encoding="utf-8"))["files"] if os.path.isfile(bp) else None
    if a.cmd == "shrink":
        new = {rel: len(f) if base is None else min(len(f), base.get(rel, 0)) for rel, f in sorted(found.items())}
        new = {k: v for k, v in new.items() if v}
        doc = {"format": "realm-l10n-literal-baseline/1",
               "doc": "Player-facing literals still in code, per file (literal_lint.py). A count can only fall: move the words to game/ui/strings/en_ui.json, then run shrink.",
               "total": sum(new.values()), "files": new}
        with open(bp, "w", encoding="utf-8", newline="\n") as f:
            json.dump(doc, f, indent=1)
            f.write("\n")
        print(f"literal_lint: baseline {doc['total']} literals in {len(new)} files")
        return 0
    errs = []
    base = base or {}
    for rel in sorted(set(found) | set(base)):
        n, b = len(found.get(rel, [])), base.get(rel, 0)
        if n > b:
            errs.append(f"L401 {rel}: {n} player-facing literals, baseline {b}. Put the words into game/ui/strings/en_ui.json")
            errs.extend(f"       {rel}:{ln}: {v[:110]!r}" for ln, v, *_ in found[rel][:12 if b else 40])
        elif n < b:
            errs.append(f"L402 {rel}: {n} player-facing literals, baseline {b}. Good: run shrink and commit the baseline")
    for e in errs:
        print("error:", e)
    print(f"literal_lint: {total} literals in {len(found)} files (baseline {sum(base.values())}), {sum(e[:2] == 'L4' for e in errs)} errors")
    return 1 if errs else 0


if __name__ == "__main__":
    sys.exit(main())
