#!/usr/bin/env python3
"""Takes the graders' pages (graded/out_*.tsv) into rows.tsv. A new demand (id NEW...) is only listed: it gets its number by hand.

    python3 tools/spec_ledger/merge.py [--old COMMIT_SHORT]
"""
import csv
import glob
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import ledger as L  # noqa: E402


def read(p):
    with open(p, encoding="utf-8", newline="") as f:
        return list(csv.DictReader(f, delimiter="\t", quoting=csv.QUOTE_NONE))


def main():
    rows = read(L.ROWS)
    by, n = {r["id"]: r for r in rows}, 0
    for r in rows:
        for c in L.COLS:
            r.setdefault(c, "-")
            r[c] = r[c] or "-"
    for p in sorted(glob.glob(os.path.join(HERE, "graded", "out_*.tsv"))):
        for g in read(p):
            if g["id"] not in by:
                print("NEW", os.path.basename(p), g)
                continue
            r = by[g["id"]]
            for c in ("state", "proof", "gap", "measured", "evidence", "cure", "lane", "next"):
                if (g.get(c) or "").strip():
                    r[c] = g[c].strip().replace("|", "/")
            if r["state"] in ("met", "put off"):
                r["gap"] = "-"
            r["graded"] = "yes"
            n += 1
    print(n, "rows graded;", "without a grade:", [r["id"] for r in rows if not r.get("graded")][:40])
    with open(L.ROWS, "w", encoding="utf-8", newline="") as f:
        f.write("\t".join(L.COLS) + "\n")
        for r in rows:
            f.write("\t".join(r[c] for c in L.COLS) + "\n")


main()
