#!/usr/bin/env python3
"""Lane Y (ledger G137): minutes between two things worth acting on, per road, from country_count.gd's JSON.

  python3 tools/roadside/road_gauge.py [--strict] [--plant] count_13.json count_5.json ...

A road is one leg from town to town. Its two ends count as something to do, so a silent road shows as one long gap.
--open gauges the country between towns only: from leaving one to entering the next, the two ends counting again. A leg starts and ends at a
market cross and may cross a town on the way; what towns' people say there is the town's, not the road's. Counts from before
2026-12-23 11:00 have no "left" event: the way out is then taken to be as long as the way in.
Three tiers, each gauged by itself, so nobody can pick the kind one:
  all    every interact prompt and every card that opened by itself
  deeds  all, without watching a beast (nothing is asked and nothing is left)
  worth  deeds, without greeting a passer-by, resting at a camp and reading a post
After the roads, one line a walk and tier: the longest time with nothing at all, from the first step to the last, where arriving in a town
counts for nothing (a town asleep has nobody to speak to). More than MAX_MIN there is out of bounds too.
Prompts within SAME_S of the first are one occasion (a family on the road is one meeting, not four).
Bounds: no gap over MAX_MIN, none under MIN_MIN. --strict: exit 1 when tier `worth` breaks a bound.
--plant: drops the middle half of each road's events; a gauge that sees nothing then is broken (the run must turn red).
"""
import json
import re
import sys

MAX_MIN, MIN_MIN, SAME_S = 10.0, 2.0, 15.0
WATCH = re.compile(r"\] Watch the ")
PASSING = re.compile(r"\] (Talk to .+ bound for |Talk with the traveller|Rest at the camp|Read the road post)")
TIERS = {
    "all": lambda s: True,
    "deeds": lambda s: not WATCH.search(s),
    "worth": lambda s: not WATCH.search(s) and not PASSING.search(s),
}


def occasions(times):
    out, last = [], None
    for t in sorted(times):
        if last is None or t - last > SAME_S:
            out.append(t)
            last = t
    return out


def gauge(times, t0, t1):
    """Gaps in minutes from t0 to t1, the ends being occasions themselves."""
    inner = [t for t in occasions(times) if t0 + SAME_S < t < t1 - SAME_S]
    pts = [t0] + inner + [t1]
    return [(b - a) / 60.0 for a, b in zip(pts, pts[1:])]


def roads(doc, plant=False):
    for leg in doc["legs"]:
        ev = [e for e in doc["events"] if e["leg"] == leg["leg"]]
        t0 = leg.get("t0", min((e["t"] for e in ev), default=0.0))  # counts before 2026-12-23 have no t0
        t1 = t0 + leg["played_s"]
        acts = [e for e in ev if e["cat"] == "act"]
        if plant:
            q = (t1 - t0) / 4.0
            acts = [e for e in acts if not t0 + q < e["t"] < t1 - q]
        yield leg, t0, t1, acts


def open_country(doc, plant=False):
    """The stretches between towns: (name, t0, t1, acts)."""
    town = [e for e in doc["events"] if e["kind"] == "town"]
    walked = sum(l["metres"] for l in doc["legs"]) / max(1.0, sum(l["played_s"] for l in doc["legs"]))
    ins = [(e["t"], e["text"].replace("entered ", "")) for e in town if e["text"].startswith("entered ")]
    outs = [(e["t"], e["text"].replace("left ", "")) for e in town if e["text"].startswith("left ")]
    if not outs:
        ends = [l["t0"] + l["played_s"] for l in doc["legs"]]
        outs = [(85.0 / walked, "Belorgard")]
        for t, name in ins:
            cross = next((x for x in ends if t <= x < t + 100.0), None)
            outs.append(((2.0 * cross - t) if cross else t + 170.0 / walked, name))
    for t0, a in outs:
        nxt = next(((t, b) for t, b in ins if t > t0), None)
        if nxt is None or nxt[0] - t0 < SAME_S:
            continue
        t1, b = nxt
        if a == b:
            continue          # over the edge and back within one town
        acts = [e for e in doc["events"] if e["cat"] == "act" and t0 <= e["t"] <= t1]
        if plant:
            q = (t1 - t0) / 4.0
            acts = [e for e in acts if not t0 + q < e["t"] < t1 - q]
        yield {"leg": "%s -> %s (open)" % (a, b)}, t0, t1, acts


def whole_walk(doc, keep, plant=False):
    """(t0, t1, the longest time without an act in minutes, the minute it began)."""
    legs = list(roads(doc, plant))
    t0, t1 = legs[0][1], legs[-1][2]
    pts = [t0] + sorted(e["t"] for r in legs for e in r[3] if keep(e["text"])) + [t1]
    longest, at = max(((b - a) / 60.0, a / 60.0) for a, b in zip(pts, pts[1:]))
    return t0, t1, longest, at


def main(argv):
    strict, plant = "--strict" in argv, "--plant" in argv
    cut = open_country if "--open" in argv else roads
    bad = 0
    print("| Seed | Road | Minutes | Tier | Occasions | Shortest | Mean | Longest | Over %d | Under %d |" % (MAX_MIN, MIN_MIN))
    print("|---|---|---|---|---|---|---|---|---|---|")
    for path in [a for a in argv if not a.startswith("--")]:
        doc = json.load(open(path, encoding="utf-8"))
        for leg, t0, t1, acts in cut(doc, plant):
            for tier, keep in TIERS.items():
                g = gauge([e["t"] for e in acts if keep(e["text"])], t0, t1)
                over, under = sum(x > MAX_MIN for x in g), sum(x < MIN_MIN for x in g)
                if tier == "worth":
                    bad += over + under
                print("| %s | %s | %.1f | %s | %d | %.1f | %.1f | %.1f | %d | %d |" % (
                    doc["seed"], leg["leg"], (t1 - t0) / 60.0, tier, len(g) - 1, min(g), sum(g) / len(g), max(g), over, under))
        for tier, keep in TIERS.items():
            t0, t1, longest, at = whole_walk(doc, keep, plant)
            bad += tier == "worth" and longest > MAX_MIN
            print("| %s | the whole walk, towns' edges not counting | %.1f | %s | | | | %.1f from minute %.1f | %d | |" % (
                doc["seed"], (t1 - t0) / 60.0, tier, longest, at, longest > MAX_MIN))
    print("gaps out of bounds in tier worth: %d" % bad)
    return 1 if strict and bad else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
