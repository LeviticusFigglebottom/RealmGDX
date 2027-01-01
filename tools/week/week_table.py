#!/usr/bin/env python3
"""The week's table out of probe_week.gd's log (docs/cloud/u/WEEK.md).

  python3 -I tools/week/week_table.py <log> [--twice] [--home NAME]

One block a day: how many lines of each channel reached him, and the lines themselves, once each. --twice lists every line that came more
than once, with its days; --home NAME lists what speaks of Belorgard (or NAME) after the first hour."""
import collections
import re
import sys

ROW = re.compile(r"^WEEK (\d+) ([\d.]+) (\w+) (\S+): (.*)$")
HOME = re.compile(r"Belorgard|Flagon|Harrow|Marta\b|Wilkin\b|wayfarers' stone|market cross")


def rows(path):
    for line in open(path, encoding="utf-8", errors="replace"):
        m = ROW.match(line.rstrip("\n"))
        if m:
            yield int(m[1]), float(m[2]), m[3], m[4], m[5]


def main(argv):
    path = argv[1]
    data = list(rows(path))
    if not data:
        print("no WEEK lines in", path)
        return 1
    days = collections.defaultdict(list)
    when = collections.defaultdict(list)
    for d, h, ch, who, text in data:
        if ch not in ("state",):
            days[d].append((h, ch, who, text))
        if ch in ("notice", "said", "news", "card", "goal"):
            when[text].append("%d %05.2f %s" % (d, h, ch))
    for d in sorted(days):
        n = collections.Counter(ch for _h, ch, _w, _t in days[d])
        print("day %d: %s" % (d, ", ".join("%s %d" % kv for kv in sorted(n.items()))))
        seen = set()
        for h, ch, who, text in days[d]:
            if text in seen or ch == "bark":
                continue
            seen.add(text)
            print("  %05.2f %-6s %-28s %s" % (h, ch, who[:28], text[:260]))
    if "--twice" in argv:
        print("\ncame more than once:")
        for text, at in sorted(when.items(), key=lambda kv: -len(kv[1])):
            if len(at) > 1:
                print("  %2d x  %s   [%s]" % (len(at), text[:170], "; ".join(at[:6])))
    if "--home" in argv:
        print("\nspeaks of Belorgard:")
        for d, h, ch, who, text in data:
            if ch not in ("state", "act") and HOME.search(text):
                print("  %d %05.2f %-6s %-22s %s" % (d, h, ch, who[:22], text[:260]))
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv))
