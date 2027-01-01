#!/usr/bin/env python3
"""No building the Chronicle's plan names may be dropped without a word.

The plan of a place (chronicle/src/site_plan.cpp) takes its buildings from data/structures/settlements.json. The planner
raises a word of that list when a builder has a size for it. Until 23 December a word without one simply fell out: every
port lost its customs house, net lofts, rope walk and chapel, and no check said so.

Each word must be one of four things, or this fails:
  sized      a builder's LOT_SIZES or "footprints" of data/world/settlement_rules.json has it
  stands for "plan_words" of quarter_ground.json (towns of the country of quarters) says which sized kind is raised for it (the data's own "(toll_house variant)")
  elsewhere  "plan_elsewhere" beside it says which other part of the town raises it, or what the phrase means
Every kind in settlement_planner.gd's PLAN_SKIP needs its line in "plan_elsewhere" as well.

  python tools/worldgen/plan_kinds_lint.py [--list]
"""
import json
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
SEATS = ["palace", "fortified_manor", "manor_house", "stone_keep", "council_hall", "moot_hall", "guildhall",
         "temple_citadel", "cathedral", "monastery", "temple", "clan_hall", "longhouse"]


def words_of(entry, types):
    """The types one entry of the data can become: parse_entry of site_plan.cpp."""
    s = re.sub(r"\(.*?\)?$", "", entry).strip() if "(" in entry else entry.strip()
    s = s.rstrip("?").strip()
    s = re.sub(r" x(N|[\d.+]+)$", "", s).strip()
    out = []
    for t in (a.strip().rstrip("?") for a in s.split("|")):
        if not t:
            continue
        if " " in t and t not in types:
            t = t.rsplit(" ", 1)[1]
        out.append(t)
    if entry.startswith("seat"):
        return list(SEATS)
    return out


def sized_kinds(root):
    """Kinds the planner finds a size for: the tables plan_footprint reads, and the rules' own footprints."""
    planner = (root / "game/world/settlement/settlement_planner.gd").read_text(encoding="utf-8")
    body = planner[planner.index("static func plan_footprint("):]
    tables = dict(re.findall(r"\b([A-Z]\w+)\.((?:M3_)?LOT_SIZES)", body[:body.index("\nstatic func", 10)]))
    out = {}
    for f in sorted((root / "game/world/structures").glob("*.gd")):
        text = f.read_text(encoding="utf-8")
        name = re.search(r"^class_name (\w+)", text, re.M)
        if not name or name[1] not in tables:
            continue
        m = re.search(r"^const %s := \{(.*?)^\}" % tables[name[1]], text, re.M | re.S)
        for k in re.findall(r'&"(\w+)"\s*:\s*Vector3i', m[1]):
            out.setdefault(k, name[1])
        del tables[name[1]]
    if tables:
        raise SystemExit("plan_kinds: no LOT_SIZES found for %s" % list(tables))
    skip = re.findall(r'"(\w+)"', re.search(r"const PLAN_SKIP := \[(.*?)\]", planner, re.S)[1])
    return out, skip


def findings(settlements, rules, sized, skip):
    known = set(sized) | set(rules["footprints"])
    stands, elsewhere = rules.get("plan_words", {}), rules.get("plan_elsewhere", {})
    bad, table = [], []
    for kind, kd in settlements["kinds"].items():
        for need in ("required", "typical", "optional"):
            for entry in kd.get(need, []):
                for t in words_of(entry, known):
                    how = ("elsewhere" if t in elsewhere else "PLAN_SKIP without a reason" if t in skip else
                           "sized" if t in known else "for " + stands[t] if stands.get(t) in known else "")
                    table.append((kind, need, t, how or "DROPPED"))
                    if not how or how.startswith("PLAN_SKIP"):
                        bad.append('%s, %s: "%s" of "%s" %s' % (kind, need, t, entry, how or "is raised by nothing"))
    for t, target in stands.items():
        if t != "doc" and target not in known:
            bad.append('plan_words: "%s" stands for "%s", which has no size' % (t, target))
    for t in stands:
        if t in known and t != "doc":
            bad.append('plan_words: "%s" is a kind of its own' % t)
    for t in skip:
        if t not in elsewhere:
            bad.append('PLAN_SKIP leaves out "%s" and plan_elsewhere does not say who raises it' % t)
    return bad, table


def rules_now(root):
    """The rules' footprints with what the country of quarters lays over them."""
    read = lambda p: json.loads((root / p).read_text(encoding="utf-8"))
    over = read("data/themes/fantasy/lands/quarter_ground.json")
    return {"footprints": read("data/world/settlement_rules.json")["footprints"], "plan_words": over["plan_words"], "plan_elsewhere": over["plan_elsewhere"]}


def main(argv):
    read = lambda p: json.loads((ROOT / p).read_text(encoding="utf-8"))
    sized, skip = sized_kinds(ROOT)
    bad, table = findings(read("data/structures/settlements.json"), rules_now(ROOT), sized, skip)
    if "--list" in argv:
        for row in table:
            print("%-15s %-9s %-20s %s" % row)
    for b in sorted(set(bad)):
        print("  " + b)
    owed = {t: h for t, h in rules_now(ROOT)["plan_elsewhere"].items() if "OWED" in h and t != "doc"}
    for t, h in owed.items():
        print("  owed: %s (%s)" % (t, h))
    print("plan_kinds: %d words, %d dropped, %d owed" % (len({t[2] for t in table}), len(set(bad)), len(owed)))
    return 1 if bad else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
