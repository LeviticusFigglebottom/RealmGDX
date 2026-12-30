#!/usr/bin/env python3
"""Gauge: world events. How often, how long, how they begin and end, and what is left of them.

    python3 tools/gauges/world_events.py                  six presets, ten seeds, 300 years (about 3 minutes with two jobs)
    python3 tools/gauges/world_events.py --seeds 1-3 --presets dark_age --json out.json
    python3 tools/gauges/world_events.py --player 60      the same worlds with and without a player who joins in that year, six years on
    python3 tools/gauges/world_events.py --self-test      the planted fault: a history without sieges must be caught

It steps the real Chronicle (New Journey's living politics and economy) a day at a time and reads its state, not only
its log. A row that is 0 is a kind of event the history never has. Exit 1 when an event the owner named (OWNER) is
missing from a preset or never touches most seeds within 100 years; the report is printed either way.
"""
import argparse
import collections
import glob
import json
import os
import statistics
import subprocess
import sys
from concurrent.futures import ThreadPoolExecutor

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
CH = os.path.join(ROOT, "chronicle")
BIN = os.path.join(CH, "build", "linux", "world_events")
YEAR = 360
# The owner's list (cloud brief SP, 23 December): word -> the kinds of spell that satisfy it.
OWNER = [
    ("wars", ["war"]), ("sieges", ["siege"]), ("sacks", ["sack"]), ("famines", ["famine"]), ("plagues", ["plague"]),
    ("successions", ["succession", "coup"]), ("plots", ["situation: plot_forming"]), ("feuds", ["situation: feud"]),
    ("festivals", ["festival"]), ("raids", ["caravan raid", "raiders strike", "monster raid"]),
]
ALSO = ["battle", "town captured", "revolt", "realm falls", "succession disputed", "coup", "league", "drought", "fire",
        "execution", "exile", "decree", "wedding", "election", "trial", "riot", "flood", "colony founded",
        "situation: shortage", "situation: threat", "situation: debt", "situation: missing_person", "situation: caravan_missing"]
WINDOWS = (30, 100, 300)


def build():
    subprocess.run(["make", "-s", "-j2", "build/linux/chronicle_cli"], cwd=CH, check=True, stdout=subprocess.DEVNULL)
    objs = sorted(glob.glob(os.path.join(CH, "build/linux/src/*.o"))) + sorted(glob.glob(os.path.join(CH, "build/linux/theme/*.o")))
    src = os.path.join(ROOT, "tools/gauges/world_events.cpp")
    if os.path.exists(BIN) and os.path.getmtime(BIN) > max(os.path.getmtime(p) for p in objs + [src]):
        return
    tokens = open(os.path.join(CH, "src/core_tokens.h"), encoding="utf-8").read()
    has = ["-DHAS_SIEGE_LAID"] if "EK_SIEGE_LAID" in tokens else []          # sieges are events only since cloud U's history
    subprocess.run(["g++", "-std=c++20", "-O2", "-Wall", "-Wextra", "-Wno-missing-field-initializers", "-Isrc", "-Itheme", *has, src]
                   + objs + ["-o", BIN, "-pthread"], cwd=CH, check=True)


def run(preset, seed, years, plant=None, player=None):
    cmd = [BIN, "../data/config/schema.json", f"../data/config/presets/{preset}.json", str(seed), str(years)]
    if plant:
        cmd += ["--plant", plant]
    if player is not None:
        cmd += ["--player", str(player)]
    out = subprocess.run(cmd, cwd=CH, check=True, capture_output=True, text=True).stdout
    rows = []
    for line in out.splitlines():
        k, a, b, began, ended, m, y1, y10, ruins = line.split("\t")
        rows.append({"kind": k, "start": int(a), "end": int(b), "began": began, "ended": ended, "known30d": int(m),
                     "known1y": int(y1), "known10y": int(y10), "ruins1y": int(ruins)})
    return rows


def med(v):
    return statistics.median(v) if v else 0


def top(counter, n=2):
    total = sum(counter.values()) or 1
    return ", ".join(f"{k} {100 * c // total}%" for k, c in counter.most_common(n)) or "-"


def known(rows, key):
    """Share of the events that somebody alive still knows, of those the run followed long enough."""
    v = [r[key] for r in rows if r[key] >= 0]
    return f"{100 * sum(1 for x in v if x > 0) // len(v)}%" if v else "-"


def missing(data, presets, seeds, years):
    """[(owner's word, preset, seeds that had it within a hundred years)] for every miss."""
    out, lim = [], min(100, years) * YEAR
    for word, kinds in OWNER:
        for p in presets:
            n = sum(any(r["kind"] in kinds and r["start"] < lim for r in data[(p, s)]) for s in seeds)
            if n * 2 < len(seeds):
                out.append((word, p, n))
    return out


def report(data, presets, seeds, years):
    windows = [y for y in WINDOWS if y <= years] or [years]
    pr = [f"World events: {len(presets)} presets x {len(seeds)} seeds, {years} years. Median per run; lowest to highest preset median.", ""]
    head = "| Event | " + " | ".join(f"by year {y}" for y in windows) + f" | seeds without it by year {windows[-1]} | lasts, days (median, longest) | begins from | ends by | known after 1 month / 1 year / 10 years | ruins a year later |"
    pr += [head, "|" + " --- |" * (len(windows) + 7)]
    names = [(w, k) for w, k in OWNER] + [(a, [a]) for a in ALSO]
    for word, kinds in names:
        cells = []
        for y in windows:
            per = [med([sum(r["kind"] in kinds and r["start"] < y * YEAR for r in data[(p, s)]) for s in seeds]) for p in presets]
            cells.append(f"{med(per):g} ({min(per):g} to {max(per):g})")
        rows = [r for v in data.values() for r in v if r["kind"] in kinds]
        none = sum(not any(r["kind"] in kinds for r in v) for v in data.values())
        dur = [r["end"] - r["start"] for r in rows if r["end"] > r["start"]]
        ruins = [r["ruins1y"] for r in rows if r["ruins1y"] >= 0]
        pr.append(f"| {word} | " + " | ".join(cells) + f" | {none} of {len(data)} | " + (f"{med(dur):g}, {max(dur)}" if dur else "a moment") +
                  f" | {top(collections.Counter(r['began'] for r in rows))} | {top(collections.Counter(r['ended'] for r in rows), 3)} | " +
                  (" / ".join(known(rows, k) for k in ("known30d", "known1y", "known10y")) if rows else "-") +
                  f" | {f'{100 * sum(x > 0 for x in ruins) // len(ruins)}%' if ruins else '-'} |")
    # Quiet stretches: the longest time without a war, siege, sack, famine, plague, succession, revolt or capture.
    big = {"war", "siege", "sack", "famine", "plague", "succession", "coup", "revolt", "town captured"}
    gaps = []
    for v in data.values():
        t = sorted(r["start"] for r in v if r["kind"] in big) + [years * YEAR]
        gaps.append(max((b - a for a, b in zip([0] + t, t)), default=years * YEAR) / YEAR)
    pr += ["", f"Longest stretch with no great event anywhere: median {med(gaps):.1f} years, worst {max(gaps):.1f}."]
    return "\n".join(pr)


def with_player(keys, year, jobs, span=6, plant=None):
    """Counts of the years after `year`, without a player and with one: {kind: (without, with, worlds that have it with one)}."""
    def both(k):
        return [[r["kind"] for r in run(*k, year + span, player=p, plant=plant if p is not None else None) if r["start"] >= year * YEAR] for p in (None, year)]
    with ThreadPoolExecutor(jobs) as ex:
        got = list(ex.map(both, keys))
    kinds = sorted({x for g in got for part in g for x in part} | set(ALSO) | {k for _, ks in OWNER for k in ks})
    return {k: (sum(g[0].count(k) for g in got), sum(g[1].count(k) for g in got), sum(k in g[1] for g in got)) for k in kinds}


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--presets", default="")
    ap.add_argument("--seeds", default="1-10")
    ap.add_argument("--years", type=int, default=300)
    ap.add_argument("--jobs", type=int, default=2)
    ap.add_argument("--json")
    ap.add_argument("--player", type=int, help="a player joins in this year; what the next six years hold with and without one")
    ap.add_argument("--self-test", action="store_true")
    a = ap.parse_args()
    build()
    presets = a.presets.split(",") if a.presets else sorted(os.path.basename(p)[:-5] for p in glob.glob(os.path.join(ROOT, "data/config/presets/*.json")))
    lo, _, hi = a.seeds.partition("-")
    seeds = list(range(int(lo), int(hi or lo) + 1))
    if a.self_test:
        seeds, ok = [1, 2, 3], True
        whole = {("dark_age", s): run("dark_age", s, 100) for s in seeds}
        for word, kinds in (("sieges", "siege"), ("plagues", "plague")):
            blind = {("dark_age", s): run("dark_age", s, 100, kinds) for s in seeds}
            before = any(m[0] == word for m in missing(whole, ["dark_age"], seeds, 100))
            after = any(m[0] == word for m in missing(blind, ["dark_age"], seeds, 100))
            good = not before and after
            ok = ok and good
            print(f"{'PASS' if good else 'FAIL'} [a history without {word} is caught, the whole one is not]")
        k = [("old_empire", s) for s in seeds]                 # the roads take caravans only while a player lives in the world
        for plant, want in ((None, True), ("caravan raid", False)):
            n = with_player(k, 20, a.jobs, plant=plant)["caravan raid"]
            good = (n[1] > 2 * n[0]) == want
            ok = ok and good
            print(f"{'PASS' if good else 'FAIL'} [the caravans a lived-in world loses {'are' if want else 'planted away are not'} found: {n}]")
        return 0 if ok else 1
    keys = [(p, s) for p in presets for s in seeds]
    if a.player is not None:
        print(f"{len(keys)} worlds, years {a.player} to {a.player + 6}; a player joins the greatest town at the start.\n")
        print("| Event | without a player | with one | worlds that have it with one |\n| --- | --- | --- | --- |")
        for k, (x, y, n) in with_player(keys, a.player, a.jobs).items():
            print(f"| {k} | {x} | {y} | {n} of {len(keys)} |")
        return 0
    with ThreadPoolExecutor(a.jobs) as ex:
        data = dict(zip(keys, ex.map(lambda k: run(k[0], k[1], a.years), keys)))
    print(report(data, presets, seeds, a.years))
    miss = missing(data, presets, seeds, a.years)
    print("\nMISSING or rare (fewer than half the seeds within a hundred years):" if miss else "\nEverything on the owner's list happens in at least half the seeds of every preset.")
    for w in dict.fromkeys(m[0] for m in miss):
        print(f"  {w}: " + ", ".join(f"{p} {n} of {len(seeds)}" for x, p, n in miss if x == w))
    if a.json:
        with open(a.json, "w") as f:
            json.dump({f"{p}/{s}": v for (p, s), v in data.items()}, f)
    return 1 if miss else 0


if __name__ == "__main__":
    sys.exit(main())
