#!/usr/bin/env python3
"""Gauge: determinism. The same seed and the same deeds must give the same history, whatever way it is reached.

    python3 tools/gauges/same_history.py                 the history: six presets, two seeds, a year (about a minute; --days 720 for two)
    python3 tools/gauges/same_history.py --valley        the walked town too: needs Godot (GODOT=... or the cloud toolchain)
    python3 tools/gauges/same_history.py --self-test     planted fault: one sack of grain more on day 40 must be named

The first difference is named by day and by part of the world (the save's chunks). Exit 1 on any difference.
"""
import argparse
import glob
import os
import subprocess
import sys
import tempfile
from concurrent.futures import ThreadPoolExecutor

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
CH = os.path.join(ROOT, "chronicle")
BIN = os.path.join(CH, "build", "linux", "same_history")
GODOT = os.environ.get("GODOT") or os.path.join(os.environ.get("REALMGDX_CLOUD_CACHE", "/home/user/.cache/realmgdx-cloud"), "godot", "godot")
PART = {"PERS": "people", "HOUS": "households", "SETL": "settlements", "BLDG": "buildings", "PROV": "provinces", "FCTN": "realms", "PRTY": "armies and caravans",
        "SITE": "sites", "EVNT": "events", "INFO": "memories", "RELN": "relations", "SITU": "situations", "ANML": "animals", "PSLT": "players", "SCHD": "clock",
        "KNOB": "settings", "DIRV": "decrees", "deeds": "event count", "QURY": "queries"}
WAYS = [("again, another process", "day", []), ("hour by hour", "hour", []), ("uneven steps", "odd", []), ("eight workers", "threads8", [])]


def build():
    subprocess.run(["make", "-s", "-j2", "build/linux/chronicle_cli"], cwd=CH, check=True, stdout=subprocess.DEVNULL)
    objs = sorted(glob.glob(os.path.join(CH, "build/linux/src/*.o"))) + sorted(glob.glob(os.path.join(CH, "build/linux/theme/*.o")))
    src = os.path.join(ROOT, "tools/gauges/same_history.cpp")
    if os.path.exists(BIN) and os.path.getmtime(BIN) > max(os.path.getmtime(p) for p in objs + [src]):
        return
    subprocess.run(["g++", "-std=c++20", "-O2", "-Wall", "-Wextra", "-Wno-missing-field-initializers", "-Isrc", "-Itheme", src]
                   + objs + ["-o", BIN, "-pthread"], cwd=CH, check=True)


def read(path):
    out = {}
    with open(path, encoding="utf-8") as f:
        for line in f:
            t = line.split()
            if t:
                out[int(t[0])] = dict(x.split("=", 1) for x in t[1:])
    return out


def first_difference(a, b):
    """'' when every day both runs saw is the same; else the first day and the parts that differ."""
    days = sorted(set(a) & set(b))
    if not days:
        return "no day in common"
    if max(a) != max(b):
        return f"one ends on day {max(a)}, the other on day {max(b)}"
    for d in days:
        parts = [k for k in sorted(set(a[d]) | set(b[d])) if a[d].get(k) != b[d].get(k)]
        if parts:
            return f"day {d}: " + ", ".join(PART.get(p, p) for p in parts)
    return ""


def world(tmp, preset, seed, days, plant=False):
    base = [BIN, "../data/config/schema.json", f"../data/config/presets/{preset}.json", str(seed), str(days)]
    name = os.path.join(tmp, f"{preset}_{seed}")

    def go(tag, way, extra):
        p = subprocess.run(base + [way, "--out", f"{name}_{tag}"] + extra, cwd=CH, capture_output=True, text=True)
        if p.returncode:
            raise RuntimeError(p.stderr)
        return p.stdout.split(), read(f"{name}_{tag}")
    said, whole = go("a", "day", ["--save", f"{days // 2}:{name}.sav"])
    res = [("deeds taken", f"{said[1]}" if int(said[1]) > 5 and int(said[5]) == 0 else f"FAULT only {said[1]} deeds, {said[5]} refused")]
    for i, (label, way, extra) in enumerate(WAYS):
        res.append((label, first_difference(whole, go(str(i), way, extra + (["--plant"] if plant and i == 0 else []))[1])))
    res.append(("saved and loaded half way", first_difference(whole, go("l", "day", ["--load", f"{name}.sav"])[1])))
    return res


def valley(tmp):
    """The walked town (game/tests/gauges/gauge_same_town.gd), one process a way."""
    def go(tag, *extra, fps=(), script="gauge_same_town"):
        out = os.path.join(tmp, tag)
        env = dict(os.environ, XDG_DATA_HOME=os.path.join(tmp, "home_" + tag), HOME=os.path.join(tmp, "home_" + tag))
        os.makedirs(env["HOME"], exist_ok=True)
        p = subprocess.run(["timeout", "900", GODOT, "--headless", *fps, "--path", os.path.join(ROOT, "game"), "--script", f"res://tests/gauges/{script}.gd", "--",
                            f"out={out}", *extra], env=env, capture_output=True, text=True, errors="replace")
        text = p.stdout + p.stderr
        if p.returncode or not os.path.exists(out):
            raise RuntimeError(f"{tag}: exit {p.returncode}\n" + text[-3000:])
        if "SCRIPT ERROR" in text:
            print(f"  note: {text.count('SCRIPT ERROR')} script errors in the run '{tag}'")
        return read(out)
    sav = os.path.join(tmp, "town.rlmsav")
    whole = go("a", f"save={sav}", "twice=1")
    res = [("twice in one process", first_difference(whole, read(os.path.join(tmp, "a.twice"))))]
    with ThreadPoolExecutor(2) as ex:      # two at a time: the valley scene takes some 3 GB
        runs = {t: ex.submit(go, t, *x, **kw) for t, x, kw in [
            ("b", (), {}), ("t", ("threads=4",), {}), ("l", (f"load={sav}",), {}), ("p", ("plant=1",), {}),
            ("w60", ("hours=1", "walk=1"), {"fps": ("--fixed-fps", "60"), "script": "gauge_same_frames"}), ("w30", ("hours=1", "walk=1"), {"fps": ("--fixed-fps", "30"), "script": "gauge_same_frames"}),
            ("f60", (), {"fps": ("--fixed-fps", "60"), "script": "gauge_same_frames"}), ("f30", (), {"fps": ("--fixed-fps", "30"), "script": "gauge_same_frames"})]}
        r = {t: f.result() for t, f in runs.items()}
    res.append(("again, another process", first_difference(whole, r["b"])))
    res.append(("four workers", first_difference(whole, r["t"])))
    res.append(("saved and loaded half way", first_difference(whole, r["l"])))
    for x, y, what in (("f60", "f30", "the real scene at 60 and at 30 frames, two hours, he stands"), ("w60", "w30", "the same, one hour, he walks a square")):
        hours = [h for h in sorted(r[x]) if r[x][h] != r[y].get(h)]
        parts = sorted({k for h in hours for k in r[x][h] if r[x][h][k] != r[y].get(h, {}).get(k)})
        res.append((what, f"{len(hours)} of {len(r[x])} hours differ, in: {', '.join(parts)}" if hours else ""))
    planted = first_difference(whole, r["p"])
    res.append(("planted: one coin more on day 3 is named", "" if planted.startswith("day 3:") else f"FAULT: '{planted}'"))
    print(f"  the planted coin: {planted}")
    return res


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--days", type=int, default=360)
    ap.add_argument("--seeds", default="1,3")
    ap.add_argument("--jobs", type=int, default=2)
    ap.add_argument("--valley", action="store_true")
    ap.add_argument("--self-test", action="store_true")
    a = ap.parse_args()
    build()
    with tempfile.TemporaryDirectory() as tmp:
        if a.self_test:
            res = dict(world(tmp, "dark_age", 1, 120, plant=True))
            got = res["again, another process"]
            clean = not any(v for k, v in res.items() if k not in ("again, another process", "deeds taken"))
            print("PASS" if got.startswith("day 40:") and clean else "FAIL", f"[one sack more on day 40 is named: {got}]")
            return 0 if got.startswith("day 40:") and clean else 1
        presets = sorted(os.path.basename(p)[:-5] for p in glob.glob(os.path.join(ROOT, "data/config/presets/*.json")))
        keys = [(p, int(s)) for p in presets for s in a.seeds.split(",")]
        with ThreadPoolExecutor(a.jobs) as ex:
            rows = list(ex.map(lambda k: world(tmp, k[0], k[1], a.days), keys))
        print(f"The history: {a.days} days, two people acting in it. 'same' = every day, every part.\n")
        print("| World | " + " | ".join(l for l, _ in rows[0]) + " |\n|" + " --- |" * (len(rows[0]) + 1))
        bad = 0
        for k, r in zip(keys, rows):
            print(f"| {k[0]} {k[1]} | " + " | ".join(v or "same" for _, v in r) + " |")
            bad += sum(1 for l, v in r if (v and l != "deeds taken") or v.startswith("FAULT"))
        if a.valley:
            res = valley(tmp)
            print("\nThe walked town, ten days with a player who trades, works, talks and steals:\n\n| Way | Result |\n| --- | --- |")
            for l, v in res:
                print(f"| {l} | {v or ('caught' if l.startswith('planted') else 'same')} |")
                bad += bool(v)
    print(f"\n{bad} difference(s).")
    return 1 if bad else 0


if __name__ == "__main__":
    sys.exit(main())
