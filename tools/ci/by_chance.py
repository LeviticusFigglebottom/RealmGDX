#!/usr/bin/env python3
"""Reads the logs of by_chance.sh and says which rows turned: rows red in some runs and not in others.

    python3 tools/ci/by_chance.py DIR      exit 0 no row turned, 1 some row turned, 2 nothing to read

A row is known by its text without its figures, so "(3.05 m)" and "(2.90 m)" are one row. A run that was cut or
crashed (rc 124, 137, 139 ...) is counted beside the rows and is no verdict on them.
"""
import collections
import glob
import os
import re
import sys

RED = re.compile(r"^\s*(?:\[FAIL\]|CHECK FAIL|FAIL(?:ED)?\b:?)\s*(.+)$")
CUT = {"124", "134", "137", "139"}


def row(text):
    text = re.split(r"\s(?:--|\[\d+ bad)|\s\{|\s\[\[|:\s", text, maxsplit=1)[0]
    return re.sub(r"(?<![A-Za-z\d])-?\d+(?:\.\d+)?", "#", text).strip()


def read(path):
    reds, rc = set(), "?"
    with open(path, encoding="utf-8", errors="replace") as f:
        for line in f:
            m = RED.match(line)
            if m:
                reds.add(row(m.group(1)))
            m = re.match(r"BY_CHANCE rc=(-?\d+)", line)
            if m:
                rc = m.group(1)
    return reds, rc


def report(folder):
    runs, cut = {}, []
    for path in sorted(glob.glob(os.path.join(folder, "*.log"))):
        name = os.path.basename(path)[:-4]
        reds, rc = read(path)
        if rc in CUT or rc == "?":
            cut.append((name, rc))
            continue
        if rc != "0" and not reds:
            reds = {"(red without a row: rc %s)" % rc}
        runs[name] = reds
    if not runs:
        return 2, ["nothing to read in " + folder] + ["cut: %s rc %s" % c for c in cut]
    out = ["%d runs, %d wholly green, %d cut" % (len(runs), sum(not r for r in runs.values()), len(cut))]
    seen = collections.Counter(r for reds in runs.values() for r in reds)
    turned = 0
    for r, n in seen.most_common():
        turns = n < len(runs)
        turned += turns
        where = "" if not turns else " in " + ", ".join(k for k, v in runs.items() if r in v)
        out.append("%s %d of %d: %s%s" % ("TURNS" if turns else "ALWAYS RED", n, len(runs), r, where))
    out += ["cut: %s rc %s" % c for c in cut]
    return (1 if turned else 0), out


if __name__ == "__main__":
    if len(sys.argv) != 2:
        sys.exit(__doc__)
    code, lines = report(sys.argv[1])
    print("\n".join(lines))
    sys.exit(code)
