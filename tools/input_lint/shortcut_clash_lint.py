#!/usr/bin/env python3
"""Hidden shortcut lint (Combat spec docs/COMBAT_CONTROLS_AUDIT_SPEC.md 1.12, PR #31).

`data/input/actions.json` is meant to be the only key map, and `input_lint.py` checks it. But some
scenes register their own InputMap actions from key names written as strings (for example the
valley's `_VALLEY_SHORTCUT_SPECS`), which `input_lint.py --strict-raw` cannot see. This lint finds
those hidden bindings, says which actions.json keys they clash with, and stops new ones.

    python3 -I -B tools/input_lint/shortcut_clash_lint.py check
    python3 -I -B tools/input_lint/shortcut_clash_lint.py report --out docs/input-clashes/CLASHES.md
    python3 -I -B tools/input_lint/shortcut_clash_lint.py shrink

Codes:
  H01 error    a hidden binding whose action is not in the baseline (add it to actions.json instead)
  H02 error    a canonical action list names an id that actions.json lacks (the scene skips it silently)
  H05 error    a debug-only action (context "debug") read by a scene a player walks, with no developer gate. The
               clash check compares keys within a context, so such an action can take the key of a world action
               unseen (photo mode sat on Tab and took the next-spell key). Give it the "world" context, or gate it
               (`_dev_shortcuts and ...` on the line, or `if not _dev_shortcuts: return` above it in the function)
  C01 warning  a hidden key is also the default key of an actions.json action active in world play
               (or in menus, for files under game/ui/screens/)
  C02 warning  a hidden chord's modifier is held for a world action, so doing that action plus the
               base key fires the shortcut (Shift+W while sprinting forward)
  C03 warning  two hidden bindings in one file share a key
  H03 info     an InputMap.add_action call this lint could not trace to keys
  H04 info     a baseline action that has gone (run `shrink`)
"""
from __future__ import annotations

import argparse
import json
import re
import sys
from dataclasses import dataclass, field
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
BASELINE = Path(__file__).resolve().parent / "shortcut_baseline.json"
ACTIONS = "data/input/actions.json"
SKIP_DIRS = {".godot", "bin", "results", ".git", "__pycache__"}
MENU_PATHS = ("game/ui/screens/",)  # modal screens: compare against menu-context keys
MOD_KEYS = {"shift": "KEY_SHIFT", "ctrl": "KEY_CTRL", "alt": "KEY_ALT", "meta": "KEY_META"}

# Scenes that are developer demos from end to end: every key in them is a developer's.
DEMO_FILES = {
    "game/scenes/slice/slice.gd": "the reference slice, a render demo no menu opens",
    "game/rendering/feature_overlay.gd": "the render feature overlay, mounted by the reference slice only",
}
READS_ACTION = r"(?:is_action\w*|_\w*pressed|_edge|_strength)\s*\([^()]*?"
DEV_GATE_LINE = re.compile(r"(?<!not )\b_\w*dev_shortcuts\b")
DEV_GATE_RETURN = re.compile(r"\bnot\s+_\w*dev_shortcuts\s*:\s*\n\s*return")
CONST_SN = re.compile(r"^[ \t]*const\s+(\w+)\s*(?::\s*\w+)?\s*:?=\s*&\"(\w+)\"", re.M)
CONST_STR = re.compile(r"^[ \t]*const\s+(\w+)\s*(?::\s*\w+)?\s*:?=\s*\"([^\"]*)\"", re.M)
CONST_BLOCK = re.compile(r"^[ \t]*const\s+(\w+)\s*(?::\s*[\w\[\]]+)?\s*:?=\s*([\[{])", re.M)
SPEC_DICT = re.compile(r"\{\s*\"action\"\s*:\s*&\"(\w+)\"\s*,\s*\"keys\"\s*:\s*\[(.*?)\]\s*\}", re.S)
SPEC_KEY = re.compile(r"\{\s*\"name\"\s*:\s*\"(\w+)\"(.*?)\}", re.S)
MAP_PAIR = re.compile(r"&\"(\w+)\"\s*:\s*\"((?:KEY|MOUSE_BUTTON|JOY_BUTTON)_\w+)\"")
ROW_PAIR = re.compile(r"\[\s*&\"(\w+)\"\s*,\s*\"((?:KEY|MOUSE_BUTTON|JOY_BUTTON)_\w+)\"")
FUNC = re.compile(r"^[ \t]*(?:static\s+)?func\s+(\w+)", re.M)
ADD_ACTION = re.compile(r"InputMap\s*\.\s*add_action\s*\(\s*([&\"\w]+)")
TOKEN_LIT = re.compile(r"key_token_to_event\s*\(\s*\"((?:KEY|MOUSE_BUTTON|JOY_BUTTON)_\w+)\"\s*\)")
TOKEN_FMT = re.compile(r"key_token_to_event\s*\(\s*\"KEY_F%d\"\s*%\s*\(\s*(\w+)\s*\+\s*(\d+)\s*\)")
FIND_KC = re.compile(r"find_keycode_from_string\s*\(\s*(\w+|\"\w+\")\s*\)")
FOR_IN = re.compile(r"for\s+(\w+)\s*(?::\s*\w+)?\s+in\s+(\w+)(\.size\(\)|\.keys\(\))?")
WHOLE_TABLE = re.compile(r"actions_ordered|apply_slot_to_input_map|register_defaults_to_input_map")
DEF_ARG = re.compile(r"get_action_def\s*\(\s*(?:String\s*\(\s*)?(\w+)")
FOR_INLINE = re.compile(r"for\s+(\w+)\s*(?::\s*\w+)?\s+in\s+\[(.*?)\]")
STRUCT_KEY = re.compile(r"(?:key_token_to_event|find_keycode_from_string)\s*\(\s*String\s*\(")


@dataclass
class Binding:
    path: str
    line: int
    action: str
    key: str
    mods: tuple = ()
    how: str = ""

    @property
    def label(self) -> str:
        return "+".join([m.capitalize() for m in self.mods] + [self.key])


@dataclass
class Scan:
    bindings: list = field(default_factory=list)
    canonical: list = field(default_factory=list)   # (path, line, list_name, action_id)
    unresolved: list = field(default_factory=list)  # (path, line, text)
    keyless: list = field(default_factory=list)     # (path, line, action)


def is_test(rel: str) -> bool:
    parts = rel.split("/")
    return "tests" in parts or parts[-1].startswith("test_")


def blank_comments(text: str) -> str:
    out = []
    for line in text.splitlines():
        q, cut = None, len(line)
        for i, ch in enumerate(line):
            if q:
                if ch == q and line[i - 1] != "\\":
                    q = None
            elif ch in "\"'":
                q = ch
            elif ch == "#":
                cut = i
                break
        out.append(line[:cut])
    return "\n".join(out)


def line_of(text: str, pos: int) -> int:
    return text.count("\n", 0, pos) + 1


def block_end(text: str, start: int) -> int:
    depth, q = 0, None
    for i in range(start, len(text)):
        ch = text[i]
        if q:
            if ch == q and text[i - 1] != "\\":
                q = None
            continue
        if ch == '"':
            q = ch
        elif ch in "[{(":
            depth += 1
        elif ch in "]})":
            depth -= 1
            if depth == 0:
                return i + 1
    return len(text)


def norm_key(name: str) -> str:
    return name if name.startswith(("KEY_", "MOUSE_BUTTON_", "JOY_")) else "KEY_" + name.upper()


def scan_file(rel: str, raw: str, res: Scan) -> None:
    text = blank_comments(raw)
    if "InputMap" not in text or "add_action" not in text:
        return
    sn = dict(CONST_SN.findall(text))
    strs = dict(CONST_STR.findall(text))
    blocks = {}
    for m in CONST_BLOCK.finditer(text):
        s = m.start(2)
        blocks[m.group(1)] = (s, text[s:block_end(text, s)])
    traced: set[str] = set()

    for m in SPEC_DICT.finditer(text):
        for k in SPEC_KEY.finditer(m.group(2)):
            mods = tuple(md for md in ("shift", "ctrl", "alt", "meta") if re.search(rf"\"{md}\"\s*:\s*true", k.group(2)))
            res.bindings.append(Binding(rel, line_of(text, m.start(2) + k.start()), m.group(1), norm_key(k.group(1)), mods, "spec"))
        traced.add(m.group(1))
    for pat, how in ((MAP_PAIR, "map"), (ROW_PAIR, "row")):
        for m in pat.finditer(text):
            res.bindings.append(Binding(rel, line_of(text, m.start()), m.group(1), m.group(2), (), how))
            traced.add(m.group(1))

    funcs = [(m.group(1), m.start()) for m in FUNC.finditer(text)] + [("<end>", len(text))]
    for (fname, fs), (_, fe) in zip(funcs, funcs[1:]):
        body = text[fs:fe]
        adds = list(ADD_ACTION.finditer(body))
        if not adds:
            continue
        loops = {m.group(1): (m.group(2), m.group(3)) for m in FOR_IN.finditer(body)}
        inline = {m.group(1): re.findall(r"&\"(\w+)\"", m.group(2)) for m in FOR_INLINE.finditer(body)}
        whole_table = bool(WHOLE_TABLE.search(body))
        def_args = set(DEF_ARG.findall(body))
        for var in def_args:
            if var in loops and not loops[var][1] and loops[var][0] in blocks:
                s0, blk = blocks[loops[var][0]]
                for am in re.finditer(r"&\"(\w+)\"", blk):
                    res.canonical.append((rel, line_of(text, s0 + am.start()), loops[var][0], am.group(1)))
            elif var in sn:
                res.canonical.append((rel, line_of(text, fs), var, sn[var]))
        for ai, a in enumerate(adds):
            arg = a.group(1)
            seg = body[a.end():adds[ai + 1].start() if ai + 1 < len(adds) else len(body)]
            lits, fmt, kcs = TOKEN_LIT.findall(seg), TOKEN_FMT.search(seg), FIND_KC.findall(seg)
            from_struct = bool(STRUCT_KEY.search(seg))
            ln = line_of(text, fs + a.start())
            if arg in def_args:
                continue  # keys come from actions.json; a missing id is H02
            names: list[str] = []
            if arg.startswith("&\""):
                names = [arg[2:].rstrip("\"")]
            elif arg in sn:
                names = [sn[arg]]
            elif arg in inline:
                names = inline[arg]
            elif arg in loops and not loops[arg][1] and loops[arg][0] in blocks:
                names = re.findall(r"&\"(\w+)\"", blocks[loops[arg][0]][1])
            if not names and whole_table:
                continue  # registers every actions.json action
            if not names and from_struct and traced:
                continue  # keys read from a spec, map or row table extracted above
            if names and all(n in traced for n in names):
                continue
            keys: list[tuple[str, str]] = []
            if fmt:
                idx_var, off = fmt.group(1), int(fmt.group(2))
                src = loops.get(idx_var, (None, None))[0]
                if src in blocks:
                    for i, n in enumerate(re.findall(r"&\"(\w+)\"", blocks[src][1])):
                        res.bindings.append(Binding(rel, ln, n, f"KEY_F{i + off}", (), "f-index"))
                        traced.add(n)
                    continue
            for kc in kcs:
                v = kc.strip("\"") if kc.startswith("\"") else strs.get(kc)
                if v:
                    keys.append((norm_key(v), "keyname"))
            if len(names) == 1:
                keys += [(lit, "literal") for lit in lits]
            if names and keys:
                for n in names:
                    for k, how in keys:
                        res.bindings.append(Binding(rel, ln, n, k, (), how))
                    traced.add(n)
            elif names and not lits and not kcs and not fmt and not from_struct:
                res.keyless += [(rel, ln, n) for n in names if n not in traced]
            else:
                res.unresolved.append((rel, ln, body[a.start():a.end() + 40].split("\n")[0]))


def scan(root: Path = ROOT) -> Scan:
    res = Scan()
    base = root / "game"
    for p in sorted(base.rglob("*.gd")) if base.exists() else []:
        rel = p.relative_to(root).as_posix()
        if SKIP_DIRS.intersection(p.relative_to(root).parts) or is_test(rel):
            continue
        scan_file(rel, p.read_text(encoding="utf-8", errors="replace"), res)
    return res


def ungated_debug_reads(actions: list, root: Path = ROOT) -> list:
    """[(path, line, action id, world actions on the same default key)] for H05."""
    debug = {a["id"]: a for a in actions if contexts_of(a) == {"debug"}}
    owners: dict[str, list[str]] = {}
    for a in actions:
        if "world" in contexts_of(a):
            for k in a.get("default_keys", []):
                owners.setdefault(k, []).append(a["id"])
    out = []
    base = root / "game"
    for p in sorted(base.rglob("*.gd")) if base.exists() else []:
        rel = p.relative_to(root).as_posix()
        if SKIP_DIRS.intersection(p.relative_to(root).parts) or is_test(rel) or "tools" in rel.split("/") or rel in DEMO_FILES:
            continue
        raw = p.read_text(encoding="utf-8", errors="replace")
        if not any(i in raw for i in debug):
            continue
        text = blank_comments(raw)
        names = {f'&"{i}"': i for i in debug} | {f'"{i}"': i for i in debug}
        names |= {const: i for const, i in CONST_SN.findall(text) if i in debug}
        funcs = [m.start() for m in FUNC.finditer(text)]
        lines = text.splitlines(keepends=True)
        pos = 0
        for ln, line in enumerate(lines, 1):
            for name, aid in names.items():
                if not re.search(READS_ACTION + r"(?<![\w&])" + re.escape(name) + r"(?!\w)", line):
                    continue
                start = max([f for f in funcs if f <= pos], default=0)
                if DEV_GATE_LINE.search(line) or DEV_GATE_RETURN.search(text[start:pos]):
                    continue
                shared = sorted({o for k in debug[aid].get("default_keys", []) for o in owners.get(k, [])})
                out.append((rel, ln, aid, shared))
            pos += len(line)
    return out


def load_actions(root: Path = ROOT) -> list:
    return json.loads((root / ACTIONS).read_text())["actions"]


def contexts_of(a: dict) -> set:
    c = a.get("context")
    return set(c) if isinstance(c, list) else {c}


def analyse(sc: Scan, actions: list):
    by_id = {a["id"]: a for a in actions}
    keymaps: dict[str, dict[str, list[str]]] = {"world": {}, "menu": {}}
    for a in actions:
        for ctx in contexts_of(a) & set(keymaps):
            for k in a.get("default_keys", []):
                keymaps[ctx].setdefault(k, []).append(a["id"])
    world_keys = keymaps["world"]
    clashes = []
    for b in sc.bindings:
        if b.action in by_id:
            continue  # same action as the table, only a fallback
        ctx = "menu" if b.path.startswith(MENU_PATHS) else "world"
        hits = [x for x in keymaps[ctx].get(b.key, []) if x != b.action]
        if hits and not b.mods:
            where = "world play" if ctx == "world" else "menus"
            clashes.append(("C01", b, f"{b.label} is also {', '.join(hits)} in {where}; both actions match the press"))
        elif hits and b.mods:
            held = [x for m in b.mods for x in world_keys.get(MOD_KEYS[m], [])]
            if held:
                clashes.append(("C02", b, f"{b.label}: {'/'.join(b.mods)} is held for {', '.join(held)}, so {', '.join(held)} plus "
                                          f"{', '.join(hits)} fires it"))
    seen: dict[tuple, Binding] = {}
    for b in sc.bindings:
        k = (b.path, b.key, b.mods)
        if k in seen and seen[k].action != b.action:
            clashes.append(("C03", b, f"{b.label} is bound to both {seen[k].action} and {b.action} in this file"))
        seen.setdefault(k, b)
    missing = [c for c in sc.canonical if c[3] not in by_id]
    return clashes, missing


def hidden_actions(sc: Scan, actions: list) -> dict:
    ids = {a["id"] for a in actions}
    out: dict[str, list[str]] = {}
    pairs = [(b.path, b.action) for b in sc.bindings] + [(p, a) for p, _, a in sc.keyless]
    for path, act in pairs:
        if act not in ids:
            out.setdefault(path, [])
            if act not in out[path]:
                out[path].append(act)
    return {k: sorted(v) for k, v in out.items()}


def report_md(sc: Scan, actions: list) -> str:
    clashes, missing = analyse(sc, actions)
    hidden = hidden_actions(sc, actions)
    ids = {a["id"] for a in actions}
    n = sum(len(v) for v in hidden.values())
    L = ["# Hidden shortcuts and key clashes", "",
         "Generated by `tools/input_lint/shortcut_clash_lint.py report`. Do not edit by hand.", "",
         f"{n} actions in {len(hidden)} files are registered from GDScript instead of `data/input/actions.json`, "
         f"and {len(clashes)} of their bindings clash with the main key map. Combat spec 1.12 asks for all of them to move "
         "into `actions.json` (which today has no modifier syntax, so the Shift and Ctrl chords need that added first).", "",
         "## Clashes", "", "| Code | File | Line | Action | What happens |", "|---|---|---|---|---|"]
    for code, b, msg in clashes:
        L.append(f"| {code} | `{b.path}` | {b.line} | `{b.action}` | {msg} |")
    if not clashes:
        L.append("| | | | | none |")
    L += ["", "## Every hidden binding", "", "| File | Line | Action | Key | Found as |", "|---|---|---|---|---|"]
    for b in sc.bindings:
        if b.action not in ids:
            L.append(f"| `{b.path}` | {b.line} | `{b.action}` | {b.label} | {b.how} |")
    L += ["", "## Actions registered with no key", ""]
    L += [f"- `{p}:{ln}` `{a}`" + (" (in actions.json)" if a in ids else " (not in actions.json)") for p, ln, a in sc.keyless] or ["- none"]
    L += ["", "## Canonical lists naming ids that actions.json lacks", "",
          "These scenes read keys from actions.json but skip an id that is not there, so the action never registers.", ""]
    L += [f"- `{p}:{ln}` `{lst}` lists `{a}`" for p, ln, lst, a in missing] or ["- none"]
    L += ["", "## Registration sites the lint could not trace", ""]
    L += [f"- `{p}:{ln}` `{t.strip()}`" for p, ln, t in sc.unresolved] or ["- none"]
    L.append("")
    return "\n".join(L)


def main(argv=None) -> int:
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    ap.add_argument("--root", type=Path, default=ROOT)
    ap.add_argument("--baseline", type=Path, default=BASELINE)
    sub = ap.add_subparsers(dest="cmd", required=True)
    sub.add_parser("check")
    r = sub.add_parser("report"); r.add_argument("--out", type=Path)
    sub.add_parser("shrink")
    args = ap.parse_args(argv)
    sc = scan(args.root)
    actions = load_actions(args.root)
    if args.cmd == "report":
        md = report_md(sc, actions)
        if args.out:
            args.out.parent.mkdir(parents=True, exist_ok=True)
            args.out.write_text(md)
        else:
            print(md)
        return 0
    data = json.loads(args.baseline.read_text())
    base = data["hidden"]
    now = hidden_actions(sc, actions)
    new = [(p, a) for p, acts in now.items() for a in acts if a not in base.get(p, [])]
    gone = [(p, a) for p, acts in base.items() for a in acts if a not in now.get(p, [])]
    clashes, missing = analyse(sc, actions)
    if args.cmd == "shrink":
        if new or missing:
            print("refusing to shrink: fix the H01/H02 errors first")
            return 1
        data["hidden"] = now
        args.baseline.write_text(json.dumps(data, indent=2, sort_keys=True) + "\n")
        print(f"baseline now {sum(len(v) for v in now.values())} hidden actions in {len(now)} files")
        return 0
    for p, a in new:
        print(f"ERROR   H01 {p} {a}: key bound in GDScript; add the action to {ACTIONS} instead (Combat spec 1.12)")
    for p, ln, lst, a in missing:
        print(f"ERROR   H02 {p}:{ln} {lst} names {a}, which {ACTIONS} lacks; the scene skips it")
    loose = ungated_debug_reads(actions, args.root)
    for p, ln, a, shared in loose:
        took = f"; its key is also {', '.join(shared)}, which it takes" if shared else ""
        print(f"ERROR   H05 {p}:{ln} {a}: a debug-only action read in a walked scene with no developer gate{took}")
    for code, b, msg in clashes:
        print(f"WARNING {code} {b.path}:{b.line} {b.action}: {msg}")
    for p, ln, t in sc.unresolved:
        print(f"INFO    H03 {p}:{ln} could not trace keys: {t.strip()}")
    for p, a in gone:
        print(f"INFO    H04 {p} {a}: no longer bound in GDScript; run `shrink`")
    errs = len(new) + len(missing) + len(loose)
    print(f"{errs} errors, {len(clashes)} warnings; {sum(len(v) for v in now.values())} hidden actions in {len(now)} files")
    return 1 if errs else 0


if __name__ == "__main__":
    sys.exit(main())
