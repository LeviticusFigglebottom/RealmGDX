#!/usr/bin/env python3
"""Every value in data/combat is read by some code, or it is struck out.

Why: data that promises and code that does not read it. First person's guard was written with a cost and an arc of its own
in profiles.json for months while the game used one rule for both views; nobody saw it, because both files were right.

What it does: takes every key of data/combat/*.json and looks for it in the scripts under game/ (tests, tools and spikes left
out): as a string, or after a dot. A key nobody names must stand in unread.json, in one of three lists:
  prose  words for the reader of the file (player_sees, used_for ...); nobody has to read them
  names  entries of a table that is walked or looked up whole (a kind of foe, a kind of hit); the table's own key is read
  owed   the data promises something the game does not do. This list may only shrink: build it, or strike the key out
It fails on a key that is unread and in no list, on one in `owed` or `prose` that code names now or that is gone (take it
off), and on a file nobody loads that is not in `files`.

What it cannot see: a key whose name also belongs to something else counts as read. The list is a lower bound.

  python tools/combat_reach/combat_reach.py            check (exit 1 on a fault)
  python tools/combat_reach/combat_reach.py --list     what is owed, by file
"""
import argparse
import json
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
LISTS = Path(__file__).with_name("unread.json")
OUT = {"tests", "tools", "spikes"}
SKIP = {"doc", "_doc", "note", "notes", "why", "comment", "_comment", "units", "sources", "source_doc"}


def scripts(root: Path) -> list[str]:
    out = []
    for p in sorted((root / "game").rglob("*.gd")):
        if OUT.isdisjoint(p.relative_to(root).parts):
            out.append(p.read_text(encoding="utf-8", errors="replace"))
    return out


def bare(text: str) -> str:
    """A script without its whole-line comments: a key named only in a remark is not read."""
    return "\n".join(line for line in text.splitlines() if not line.lstrip().startswith("#"))


def named(texts: list[str]) -> set[str]:
    out: set[str] = set()
    for t in texts:
        t = bare(t)
        out.update(re.findall(r'"([^"\n]{1,60})"', t))
        out.update(re.findall(r"\.([A-Za-z_]\w*)", t))
    return out


def unread(doc: object, words: set[str]) -> dict[str, str]:
    """{key: where it stands first} of the keys in `doc` that nobody names."""
    out: dict[str, str] = {}

    def walk(o: object, path: str) -> None:
        if isinstance(o, dict):
            for k, v in o.items():
                if k in SKIP or k.endswith("_doc"):
                    continue
                if k not in words and not re.fullmatch(r"-?\d+", k):
                    out.setdefault(k, f"{path}/{k}")
                walk(v, f"{path}/{k}")
        elif isinstance(o, list):
            for v in o:
                walk(v, path + "[]")
    walk(doc, "")
    return out


def check(docs: dict[str, object], texts: list[str], lists: dict) -> list[str]:
    words = named(texts)
    whole = "\n".join(texts)
    faults = []
    files = lists.get("files", {})
    for name, doc in sorted(docs.items()):
        loaded = re.search(r'["/]' + re.escape(name) + r'(\.json)?"', whole) is not None
        if name in files:
            if loaded:
                faults.append(f"{name}.json is loaded now: take it off `files`")
            continue
        if not loaded:
            faults.append(f"{name}.json: no script loads it")
            continue
        here = lists.get("keys", {}).get(name, {})
        now = unread(doc, words)
        said: dict[str, str] = {}
        for kind in ("prose", "names", "owed"):
            for k in here.get(kind, []):
                said[k] = kind
        for k, where in now.items():
            if k not in said:
                faults.append(f"{name}.json {where}: no script reads it")
        for k, kind in said.items():
            if k not in now and kind != "names":
                faults.append(f"{name}.json: `{k}` is read or gone now: take it off `{kind}`")
    for name in list(files) + list(lists.get("keys", {})):
        if name not in docs:
            faults.append(f"{name}.json is gone: take it off the list")
    return faults


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--list", action="store_true")
    a = ap.parse_args()
    lists = json.loads(LISTS.read_text(encoding="utf-8"))
    if a.list:
        for name, why in lists["files"].items():
            print(f"{name}.json (whole): {why}")
        for name, k in lists["keys"].items():
            if k.get("owed"):
                print(f"{name}.json: {', '.join(k['owed'])}")
        return 0
    docs = {p.stem: json.loads(p.read_text(encoding="utf-8")) for p in sorted((ROOT / "data" / "combat").glob("*.json"))}
    faults = check(docs, scripts(ROOT), lists)
    for f in faults:
        print("FAULT " + f)
    owed = sum(len(k.get("owed", [])) for k in lists["keys"].values())
    print(f"combat_reach: {len(faults)} faults; {owed} values and {len(lists['files'])} files owed")
    return 1 if faults else 0


if __name__ == "__main__":
    sys.exit(main())
