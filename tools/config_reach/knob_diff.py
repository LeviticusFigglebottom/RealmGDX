#!/usr/bin/env python3
"""knob_diff: what differs between the journeys knob_pairs.gd wrote down (cloud T, docs/cloud/t/KNOBS.md).

  python3 -I -B tools/config_reach/knob_diff.py DIR [--base base_a,base_b] [--rows 3]
Rows on which the base journeys differ among themselves (wall-clock noise) are left out everywhere.
"""
from __future__ import annotations

import argparse
import glob
import json
import os
import re

# Not something to meet: the rule table's own text, or the harness's.
IGNORE = re.compile(r"^(errors|menu|load)\.|\.hash$|^(fight\.config|spells\.knobs)|LDGR.*rules|own_rules|\.rules\.|config_overrides|\.knobs\.|knob_")


def flat(d: dict) -> dict:
    return {f"{s}.{k}": str(v) for s, rows in d.items() if isinstance(rows, dict) for k, v in rows.items()}


def load(p: str) -> dict:
    with open(p, encoding="utf-8") as f:
        return json.load(f)


def compare(base: list, other: dict) -> dict:
    """{surface: [(row, base value, other value)]} of the rows all bases agree on and `other` does not."""
    b0 = flat(base[0])
    noisy = {k for b in base[1:] for f in [flat(b)] for k in set(b0) | set(f) if b0.get(k) != f.get(k)}
    o = flat(other)
    out: dict = {}
    for k in sorted(set(b0) | set(o)):
        if k in noisy or IGNORE.search(k) or b0.get(k) == o.get(k):
            continue
        s = k.split(".")[0] if not k.startswith(("arrive.", "later.")) else ".".join(k.split(".")[:2])
        if s in ("arrive.pages", "later.pages", "save"):
            s += ":" + re.split(r"[./]", k[len(s) + 1:])[0]
        out.setdefault(s, []).append((k, b0.get(k), o.get(k)))
    return out


def main() -> None:
    ap = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    ap.add_argument("dir")
    ap.add_argument("--base", default="base_a,base_b")
    ap.add_argument("--rows", type=int, default=2)
    a = ap.parse_args()
    names = a.base.split(",")
    base = [load(os.path.join(a.dir, n + ".json")) for n in names]
    if len(base) > 1:
        f0, f1 = flat(base[0]), flat(base[1])
        noise = [k for k in set(f0) | set(f1) if f0.get(k) != f1.get(k)]
        print(f"noise rows between the bases: {len(noise)} of {len(f0)}: {sorted(noise)[:12]}")
    for p in sorted(glob.glob(os.path.join(a.dir, "*.json"))):
        n = os.path.basename(p)[:-5]
        if n in names:
            continue
        o = load(p)
        d = compare(base, o)
        print(f"## {n}: " + (("REFUSED " + str(o["refused"])) if o.get("refused") else (" ".join(f"{s}({len(r)})" for s, r in d.items()) or "NOTHING")))
        for s, r in d.items():
            for k, x, y in r[: a.rows]:
                print(f"     {k}: {str(x)[:90]!r} -> {str(y)[:90]!r}")
        if o.get("errors", {}).get("count"):
            print("     ERRORS", o["errors"]["count"], o["errors"]["lines"][:3])


if __name__ == "__main__":
    main()
