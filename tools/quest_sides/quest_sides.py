#!/usr/bin/env python3
"""quest_sides: no generated quest text names a side of the sky or a fixed road (lead, 23 December).

A made-up quest can lie anywhere, in any world, and the compass points at its real place: "the north road" written into the
text sends the player the wrong way. The words must come from the place (#site#, #place#) or from a side worked out by the
code. Looked at: every string of the quest tables of the game and of its themes, the errands and the pleas.
Not looked at: data/stories (their meetings are anchors of the walked valley, whose names are its own), and for the same
reason data/themes/*/quests/work.json: the days of a camp laid by hand (ThemeLife), where the weir and the birch stand never move;
and data/themes/*/quests/ways_down.json: the ways to Hollowbone Barrow and the Sunken Vault, two places of the home valley laid by hand (cloud DB).

    python3 tools/quest_sides/quest_sides.py              exit 1 when a text names a side
    python3 tools/quest_sides/quest_sides.py --self-test  the planted faults
"""
import glob
import json
import os
import re
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
WHERE = ["data/quests/*.json", "data/pleas/*.json", "data/themes/*/quests/*.json", "data/themes/*/pleas/*.json"]
LAID_BY_HAND = re.compile(r"^data/themes/[^/]+/quests/(work|ways_down)\.json$")
SIDE = re.compile(r"\b(north|south|east|west)(ern|wards?|-?(east|west))?\b", re.I)
SKIP = re.compile(r"^_|^(id|doc|key|schema|asset|path|model|src)$")


def strings(node, at=""):
    if isinstance(node, str):
        yield at, node
    elif isinstance(node, list):
        for i, v in enumerate(node):
            yield from strings(v, "%s[%d]" % (at, i))
    elif isinstance(node, dict):
        for k, v in node.items():
            if not SKIP.search(k):
                yield from strings(v, at + "." + k)


def faults(doc):
    # an id ("east_highroad") is no text: only what has a space in it is read
    return [(at, s) for at, s in strings(doc) if " " in s and SIDE.search(s)]


def self_test():
    bad = {"title": "The North Road", "a": [{"text": "Go west of #place#."}], "b": {"hint": "A cart from the southern gate."}}
    good = {"title": "The Road by #site#", "at": "east_highroad", "_doc": "the north road", "text": "At least a feast.", "x": "#side# of #place#"}
    ok = len(faults(bad)) == 3 and not faults(good)
    ok = ok and bool(LAID_BY_HAND.match("data/themes/x/quests/work.json")) and bool(LAID_BY_HAND.match("data/themes/x/quests/ways_down.json"))
    for made_up in ["data/themes/x/quests/town_work.json", "data/themes/x/quests/text_kinds.json", "data/quests/work.json", "data/themes/x/pleas/work.json"]:
        ok = ok and not LAID_BY_HAND.match(made_up)
    print("quest_sides self-test: %s" % ("PASS" if ok else "FAIL %s %s" % (faults(bad), faults(good))))
    return 0 if ok else 1


def main():
    if "--self-test" in sys.argv:
        return self_test()
    n, bad = 0, 0
    for pat in WHERE:
        for p in sorted(glob.glob(os.path.join(ROOT, pat))):
            if LAID_BY_HAND.match(os.path.relpath(p, ROOT).replace(os.sep, "/")):
                continue
            n += 1
            for at, s in faults(json.load(open(p, encoding="utf-8"))):
                bad += 1
                print("%s%s: %s" % (os.path.relpath(p, ROOT), at, s[:140]))
    print("quest_sides: %d files, %d texts name a side of the sky" % (n, bad))
    return 1 if bad or n < 10 else 0


if __name__ == "__main__":
    sys.exit(main())
