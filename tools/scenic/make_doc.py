#!/usr/bin/env python3
"""Writes the list in docs/cloud/y/SCENIC.md (between its LIST marks) from data/surfacing/scenic.json."""
import json, os
R = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
d = json.load(open(os.path.join(R, "data/surfacing/scenic.json"), encoding="utf-8"))
out = []
for b in sorted(d["by_biome"]):
    for pid in d["by_biome"][b]:
        p = d["places"][pid]
        out.append("| %s | **%s** `%s` | %s%s |" % (b, p["title"], pid, p["form"], (" *Best: %s.*" % p["hours"]) if p["hours"] else ""))
f = os.path.join(R, "docs/cloud/y/SCENIC.md")
s = open(f, encoding="utf-8").read()
a, b = s.index("<!-- LIST -->"), s.index("<!-- /LIST -->")
s = s[:a] + "<!-- LIST -->\n| Biome | Place | Its form, as ordered |\n| --- | --- | --- |\n" + "\n".join(out) + "\n" + s[b:]
open(f, "w", encoding="utf-8", newline="\n").write(s)
print(len(out))
