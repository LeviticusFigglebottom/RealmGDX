#!/usr/bin/env python3
"""The things won in the places' moments (data/surfacing/moments/<kind>.json, `items`), written into the game's own lists:
wild_places.json `items` (the words in a sentence), monsters/loot.json (worth, tags) and the theme's monsters/items.json (name, words).

  python3 -I -B tools/moments/moment_items.py --check     # 1 when a list lacks one or says another thing
  python3 -I -B tools/moments/moment_items.py --write
Only text is added, at the end of each list, so the files keep their shape and other lanes' rows do not move.
"""
import json
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
WILD = ROOT / "data/surfacing/wild_places.json"
LOOT = ROOT / "data/monsters/loot.json"
THEME = ROOT / "data/themes/fantasy/monsters/items.json"


def wanted(folder: Path) -> dict:
    out = {}
    for kind in json.loads((folder / "_moments.json").read_text(encoding="utf-8"))["kinds"]:
        for iid, r in json.loads((folder / f"{kind}.json").read_text(encoding="utf-8")).get("items", {}).items():
            if iid in out and out[iid] != r:
                raise SystemExit(f"{iid}: two moments give it different words")
            out[iid] = r
    return out


def holder(doc: dict) -> dict:
    return doc["items"] if isinstance(doc.get("items"), dict) else doc


def rows(iid: str, r: dict) -> tuple:
    bare = re.sub(r"^(a|an|the) ", "", r["name"])
    return (r["name"],
            {"tags": ["luxury"], "value": float(r["value"]), "uses": ["trophy"], "doc": r["desc"], "stack": 20, "unique": True},
            {"name": bare[:1].upper() + bare[1:], "desc": r["desc"]})


def add(path: Path, iid: str, value) -> None:
    """Puts one row after the last of the list the file's items lie in, or changes the row that is there."""
    text = path.read_text(encoding="utf-8")
    doc = json.loads(text)
    have = holder(doc)
    if have.get(iid) == value:
        return
    if iid in have:
        old = re.search(r'"%s":\s*' % re.escape(iid), text)
        end = json.JSONDecoder().raw_decode(text[old.end():])[1]
        text = text[:old.end()] + json.dumps(value, ensure_ascii=False) + text[old.end() + end:]
    else:
        last = list(have)[-1]
        old = re.search(r'\n(\s*)"%s":\s*' % re.escape(last), text)
        end = old.end() + json.JSONDecoder().raw_decode(text[old.end():])[1]
        text = text[:end] + ",\n" + old.group(1) + f'"{iid}": ' + json.dumps(value, ensure_ascii=False) + text[end:]
    if holder(json.loads(text)).get(iid) != value:
        raise SystemExit(f"{path}: {iid} did not go in")
    path.write_text(text, encoding="utf-8", newline="\n")


def main() -> int:
    write = "--write" in sys.argv
    bad = 0
    for iid, r in sorted(wanted(ROOT / "data/surfacing/moments").items()):
        for path, value in zip((WILD, LOOT, THEME), rows(iid, r)):
            if holder(json.loads(path.read_text(encoding="utf-8"))).get(iid) != value:
                if write:
                    add(path, iid, value)
                    print(f"{path.name}: {iid}")
                else:
                    bad += 1
                    print(f"{path.relative_to(ROOT)}: {iid} is missing or says another thing (run with --write)")
    print("moment items: %s" % ("written" if write else "%d wrong" % bad))
    return 1 if bad else 0


if __name__ == "__main__":
    sys.exit(main())
