#!/usr/bin/env python3
"""Changes cells of the ledger's rows: a TSV on standard input, `id <tab> column <tab> new text` a line."""
import csv
import os
import sys

PATH = os.path.join(os.path.dirname(os.path.abspath(__file__)), "rows.tsv")
with open(PATH, encoding="utf-8", newline="") as f:
    r = csv.DictReader(f, delimiter="\t", quoting=csv.QUOTE_NONE)
    cols, rows = r.fieldnames, list(r)
by = {x["id"]: x for x in rows}
n = 0
for line in sys.stdin:
    if line.strip():
        i, col, text = line.rstrip("\n").split("\t")
        if i not in by or col not in cols:
            sys.exit(f"no row {i} or no column {col}")
        by[i][col] = text
        n += 1
with open(PATH, "w", encoding="utf-8", newline="") as f:
    f.write("\t".join(cols) + "\n")
    for x in rows:
        f.write("\t".join(x[c] for c in cols) + "\n")
print(n, "cells set")
