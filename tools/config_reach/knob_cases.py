#!/usr/bin/env python3
"""knob_cases: the journeys that try New Journey's knobs one by one (cloud T, docs/cloud/t/KNOBS.md).

  python3 -I -B tools/config_reach/knob_cases.py cases   --out cases.json [--only key,key] [--all-options]
      one case a knob: its lowest and highest value (a choice: every option; a set: each member taken out or put in)
  python3 -I -B tools/config_reach/knob_cases.py random  --out cases.json --n 10 --seed 1     whole random settings
  python3 -I -B tools/config_reach/knob_cases.py extreme --out cases.json                     every knob lowest / highest
The cases are run by game/tests/config_live/tools/knob_pairs.gd (the walked valley) and knob_chronicle.gd (the Chronicle).
"""
from __future__ import annotations

import argparse
import json
import os
import random
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import config_reach as cr  # noqa: E402

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
EXTRA_WEIGHT = 10.0


def shown_options(kd: dict) -> list:
    """The options New Journey offers: not the unavailable ones, not the ones it leaves out with a reason."""
    off = set(kd.get("unavailable", [])) | set(kd.get("not_offered", {}) or {})
    return [o for o in kd.get("options", []) if o not in off]


def values(kd: dict) -> list:
    """[(tag, value)]: what to try a knob at, its default left out."""
    t, d = kd["type"], kd["default"]
    out = []
    if t == "bool":
        out = [("on" if not d else "off", not d)]
    elif t in ("float", "int", "macro"):
        lo, hi = kd.get("range", [0, 1])
        out = [("low", lo), ("high", hi)]
        if kd["key"].startswith("rng.salt."):
            out = [("high", 12345)]
    elif t == "enum":
        out = [(o, o) for o in shown_options(kd)]
    elif t == "set":
        for o in shown_options(kd):
            rest = [x for x in d if x != o] if o in d else list(d) + [o]
            out.append((("no_" if o in d else "with_") + o, rest))
        out.append(("empty", []))
    elif t == "int_range":
        lo, hi = kd["range"]
        out = [("low", [lo, lo]), ("high", [hi, hi])]
    elif t == "weights":
        dom = kd["domain"]
        if isinstance(dom, list):
            out = [("only_" + o, {x: (EXTRA_WEIGHT if x == o else 0.0) for x in dom}) for o in dom]
    return [(a, v) for a, v in out if v != d]


def shown(root: str) -> list:
    return [k for k in cr.load_schema(root)["knobs"] if cr.offered(k)]


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    ap.add_argument("cmd", choices=("cases", "random", "extreme"))
    ap.add_argument("--out", required=True)
    ap.add_argument("--only", default="")
    ap.add_argument("--n", type=int, default=10)
    ap.add_argument("--seed", type=int, default=1)
    a = ap.parse_args()
    knobs = shown(ROOT)
    if a.only:
        want = a.only.split(",")
        knobs = [k for k in cr.load_schema(ROOT)["knobs"] if k["key"] in want]
    out = []
    if a.cmd == "cases":
        out = [{"id": "base_a", "rows": {}}, {"id": "base_b", "rows": {}}]
        for k in knobs:
            out += [{"id": f"{k['key']}={tag}", "rows": {k["key"]: v}} for tag, v in values(k)]
    elif a.cmd == "extreme":
        for side in (0, -1):
            rows = {}
            for k in knobs:
                v = values(k)
                if v and k["type"] != "macro":
                    rows[k["key"]] = v[side][1]
            out.append({"id": "all_low" if side == 0 else "all_high", "rows": rows, "load": True})
    else:
        rnd = random.Random(a.seed)
        presets = sorted(f[:-5] for f in os.listdir(os.path.join(ROOT, "data/config/presets")) if f.endswith(".json"))
        for i in range(a.n):
            rows = {}
            for k in knobs:
                if k["type"] == "macro":
                    continue
                v = values(k)
                if k["type"] == "float":
                    lo, hi = k["range"]
                    v.append(("mid", round(rnd.uniform(lo, hi), 2)))
                if k["type"] == "int" and "divides" not in k and "multiple_of" not in k:
                    lo, hi = k["range"]
                    v.append(("mid", rnd.randint(lo, hi)))
                if v and rnd.random() < 0.8:
                    rows[k["key"]] = rnd.choice(v)[1]
            out.append({"id": f"random_{i:02d}", "rows": rows, "preset": presets[i % len(presets)], "seed": rnd.randint(1, 99999), "load": True})
    with open(a.out, "w", encoding="utf-8") as f:
        json.dump(out, f, indent=1)
    print(len(out), "cases")
    return 0


if __name__ == "__main__":
    sys.exit(main())
