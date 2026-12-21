#!/usr/bin/env python3
"""World vitality soak: does a living world stay alive, varied and answerable to small causes?

The owner's lens (docs/VISION.md section 4): a world that runs for centuries must neither converge (one realm owns
everything, everyone dies, every price pins) nor stall (nothing happens), and one small cause must matter without
blowing the world up. This tool runs the native `chronicle_cli` over presets x seeds x checkpoints and measures:

  convergence  realms alive, the top realm's share of settlements, the effective number of realms (1 / sum share^2)
  collapse     population against year 10's
  stall        events per year in each window against the first window's rate; wars and successions per century
  butterfly    two small causes at year 5 (PROBES: a ruler's temperament shifted; the first hamlet set alight): how
               far the realm map, the realms' rulers and the population have moved from the untouched run at each
               checkpoint (0 = nothing moved, 1 = all of it)

Each figure is checked against the bands in BANDS (docs/VISION.md section 4.2). Exit 1 with --strict when a preset
misses a band in more seeds than BANDS["seed_tolerance"] allows.

  python3 tools/world_vitality/world_vitality.py --cli chronicle/build/linux/chronicle_cli --out docs/WORLD_VITALITY.md
"""
from __future__ import annotations

import argparse
import concurrent.futures
import json
import os
import tempfile
import re
import statistics
import subprocess
import sys

PRESETS = ["old_empire", "dark_age", "frontier_colonies", "free_cities", "shattered_provinces", "daggerfall_classic"]
CHECKPOINTS = [10, 50, 100, 200, 300]
# Two small causes of the size a person makes: a ruler's temperament shifted, and one hamlet set alight.
PROBES = {"temper": ["--nudge", "ruler:ambitious:40@y5"], "fire": ["--ignite", "hamlet@y5"]}
# A third small cause the size of a player's first year: someone arrives in the first town at year 5, kills its
# bandit captain, settles a feud, brings 200 grain, pays off a debt, and leaves at year 6 (chronicle_cli --players).
DEEDS_SCRIPT = """y5 0 join s1
y5+60 0 deed_kill_bandit 1 s1
y5+1440 0 deed_mediate 2 s1
y5+2880 0 deed_deliver 3 s1 0 200
y5+4320 0 deed_debt 4 s1
y6 0 leave 5
"""
_deeds_path = os.path.join(tempfile.gettempdir(), "world_vitality_deeds.txt")
with open(_deeds_path, "w", encoding="utf-8", newline="\n") as _fh:
    _fh.write(DEEDS_SCRIPT)
PROBES["player"] = ["--players", _deeds_path]
# A fourth: the same year lived as the ruler of the first town's realm (taken over at year 5), who declares war on
# a neighbouring realm (cmd directive 6, DIR_DECLARE_WAR) and leaves the war to the court at year 6.
RULER_SCRIPT = """y5 0 join s1 ruler_s1
y5+60 0 cmd 1 directive 6 enemy_s1
y6 0 leave 2
"""
_ruler_path = os.path.join(tempfile.gettempdir(), "world_vitality_ruler.txt")
with open(_ruler_path, "w", encoding="utf-8", newline="\n") as _fh:
    _fh.write(RULER_SCRIPT)
PROBES["ruler"] = ["--players", _ruler_path]
STANDING_PROBES = ["player", "ruler"]

BANDS = {
    "seed_tolerance": 1,          # a preset may miss a band in at most this many seeds
    "min_eff_realms": 1.6,        # from year 100 on: the effective number of realms
    "max_top_share": 0.85,        # from year 200 on: no realm holds more than this share of settlements
    "min_realms": 2,              # at every checkpoint from year 50
    "min_pop_ratio": 0.5,         # population at each checkpoint against year 10's
    "min_event_rate_ratio": 0.4,  # events per year in each later window against the first window's
    "min_conflicts_per_century": 1,   # wars + successions + realms fallen, per century window
    # A small cause should change the particulars (who rules, which realm holds which town) and leave the world's
    # character alone (how many realms, how dominant the largest, how many people). Particulars diverging over a
    # century is the butterfly; the character moving is the blow-up.
    "butterfly_min_reach": 0.02,  # at year 100, at least half the seeds show rulers or the realm map moved this much
                                  # (also for the player's year alone: "player_powerless")
    "butterfly_max_pop": 0.25,    # at year 100, median |population change| against the untouched run
    # After a century a small cause has made a different history: who rules and which town is whose differ, and a
    # single run's numbers wander as far as another seed's would. The blow-up is a cause that pushes worlds toward a
    # different KIND of world. So at year 100, for each cause, the mean over seeds of effective realms, the top
    # realm's share and population may move by no more than this many standard errors of a difference of two means
    # (sd * sqrt(2 / seeds)): beyond chance, the cause would have changed what kind of world grows.
    "butterfly_max_shift_se": 2.0,
    # Markets keep moving (docs/VISION.md P8): from year 100 on, at most this share of (town, good) prices sit below
    # GLUT_RATIO of the good's base, and at most this share of towns hold tools at the floor (<= FLOOR_RATIO).
    "max_glut_share": 0.5,
    "max_tool_floor_share": 0.5,
}
GLUT_RATIO = 0.6
FLOOR_RATIO = 0.3
# A preset whose premise is a dominant realm (an old empire's first century) starts the convergence bands later.
CONVERGENCE_FROM = {"old_empire": 200}

_RE_HEAD = re.compile(r"population (\d+), notables (\d+).*?events (\d+): wars (\d+).*?realms fallen (\d+).*?successions (\d+)")
_RE_PRICE = re.compile(r"^\s*\[\d+\]\s+(\S+)\s+\([^)]+\)\s+base=([\d.]+)\s+price=([\d.]+)\s")
_RE_REALM = re.compile(r"^\s{2}(.+?)\s{2,}settlements\s+(\d+)\s+pop\s+(\d+).*?ruler\s+(.+?)\s*$")


SETS: list[str] = []          # --set key=value knobs for every run (e.g. world.generator=v2)


def run_cli(cli: str, root: str, preset: str, seed: int, years: int, probe: str | None) -> dict:
    cmd = [cli, "--preset", os.path.join(root, "data/config/presets", preset + ".json"), "--seed", str(seed),
           "--years", str(years), "--quiet", "--summary", "--prices", "all", "--threads", "2"]
    for kv in SETS:
        cmd += ["--set", kv]
    if probe:
        cmd += PROBES[probe]
    cp = subprocess.run(cmd, capture_output=True, text=True, timeout=1800)
    if cp.returncode != 0 or "--- summary at year" not in cp.stdout:
        raise RuntimeError("chronicle_cli failed (%d): %s" % (cp.returncode, " ".join(cmd)))
    out = cp.stdout
    rec = {"pop": 0, "events": 0, "wars": 0, "fallen": 0, "successions": 0, "realms": {}, "rulers": {}}
    pairs = glut = towns_tools = floor_tools = 0
    for ln in out.splitlines():
        pm = _RE_PRICE.match(ln)
        if pm:
            ratio = float(pm[3]) / max(1e-9, float(pm[2]))
            pairs += 1
            glut += ratio < GLUT_RATIO
            if pm[1] == "tools_weapons":
                towns_tools += 1
                floor_tools += ratio <= FLOOR_RATIO
            continue
        m = _RE_HEAD.search(ln)
        if m:
            rec.update(pop=int(m[1]), events=int(m[3]), wars=int(m[4]), fallen=int(m[5]), successions=int(m[6]))
            continue
        r = _RE_REALM.match(ln)
        if r and int(r[2]) > 0:
            rec["realms"][r[1].strip()] = int(r[2])
            rec["rulers"][r[1].strip()] = r[4]
    rec["glut_share"] = glut / pairs if pairs else 0.0
    rec["tool_floor_share"] = floor_tools / towns_tools if towns_tools else 0.0
    return rec


def shape(rec: dict) -> dict:
    tot = sum(rec["realms"].values()) or 1
    shares = [c / tot for c in rec["realms"].values()]
    return {"realms": len(shares), "top_share": max(shares) if shares else 1.0,
            "eff_realms": 1.0 / sum(s * s for s in shares) if shares else 0.0}


def ruler_move(a: dict, b: dict) -> float:
    """Share of the untouched run's realms (by settlements held) whose ruler differs or which are gone."""
    tot = sum(a["realms"].values()) or 1
    return sum(c for n, c in a["realms"].items() if b["rulers"].get(n) != a["rulers"].get(n)) / tot


def map_move(a: dict, b: dict) -> float:
    names = set(a["realms"]) | set(b["realms"])
    ta = sum(a["realms"].values()) or 1
    tb = sum(b["realms"].values()) or 1
    return 0.5 * sum(abs(a["realms"].get(n, 0) / ta - b["realms"].get(n, 0) / tb) for n in names)


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    ap.add_argument("--root", default=".")
    ap.add_argument("--cli", default="chronicle/build/linux/chronicle_cli")
    ap.add_argument("--presets", default=",".join(PRESETS))
    ap.add_argument("--seeds", default="1,2,3,4,5,6,7,8,9,10")
    ap.add_argument("--checkpoints", default=",".join(str(c) for c in CHECKPOINTS))
    ap.add_argument("--jobs", type=int, default=4)
    ap.add_argument("--out", default=None)
    ap.add_argument("--json", default=None)
    ap.add_argument("--strict", action="store_true")
    ap.add_argument("--set", action="append", default=[], help="knob=value for every run (repeatable)")
    a = ap.parse_args()
    SETS[:] = a.set
    presets = [p for p in a.presets.split(",") if p]
    seeds = [int(s) for s in a.seeds.split(",") if s]
    cps = [int(c) for c in a.checkpoints.split(",") if c]
    jobs = []
    for p in presets:
        for s in seeds:
            for y in cps:
                jobs.append((p, s, y, None))
                if y >= 50:
                    for pr in PROBES:
                        jobs.append((p, s, y, pr))
    res: dict = {}
    with concurrent.futures.ThreadPoolExecutor(max_workers=a.jobs) as ex:
        futs = {ex.submit(run_cli, a.cli, a.root, *j): j for j in jobs}
        for f in concurrent.futures.as_completed(futs):
            res[futs[f]] = f.result()
    report: dict = {}
    misses: dict = {}
    for p in presets:
        rows = []
        miss = {}
        for s in seeds:
            base = {y: res[(p, s, y, None)] for y in cps}
            first_rate = None
            prev_y = 0
            prev = {"events": 0, "wars": 0, "fallen": 0, "successions": 0}
            for y in cps:
                r = base[y]
                sh = shape(r)
                rate = (r["events"] - prev["events"]) / max(1, y - prev_y)
                if first_rate is None and y >= 50:
                    first_rate = rate
                conflicts = (r["wars"] - prev["wars"]) + (r["fallen"] - prev["fallen"]) + (r["successions"] - prev["successions"])
                per_century = conflicts * 100.0 / max(1, y - prev_y)
                row = {"seed": s, "year": y, "pop": r["pop"], **sh, "event_rate": rate, "conflicts_per_century": per_century,
                       "glut_share": r["glut_share"], "tool_floor_share": r["tool_floor_share"]}
                if y >= 50:
                    nuds = [res[(p, s, y, pr)] for pr in PROBES]
                    # the larger of the two causes' reach: who rules (people's lives diverge, as they should), the
                    # realm map (a blow-up if most of it moves) and the population
                    row["butterfly_ruler"] = max(ruler_move(r, n) for n in nuds)
                    row["butterfly_map"] = max(map_move(r, n) for n in nuds)
                    row["butterfly_pop"] = max(abs(n["pop"] - r["pop"]) / max(1, r["pop"]) for n in nuds)
                    row["butterfly_eff"] = max(abs(shape(n)["eff_realms"] - sh["eff_realms"]) for n in nuds)
                    row["butterfly_top"] = max(abs(shape(n)["top_share"] - sh["top_share"]) for n in nuds)
                    for who in STANDING_PROBES:
                        pn = nuds[list(PROBES).index(who)]
                        row[who + "_ruler"] = ruler_move(r, pn)
                        row[who + "_map"] = map_move(r, pn)
                        row[who + "_pop"] = abs(pn["pop"] - r["pop"]) / max(1, r["pop"])
                    for pr, n in zip(PROBES, nuds):
                        nsh = shape(n)
                        row["probe_" + pr] = {"eff_realms": nsh["eff_realms"], "top_share": nsh["top_share"], "pop": n["pop"]}
                rows.append(row)
                checks = []
                if y >= max(100, CONVERGENCE_FROM.get(p, 0)):
                    checks.append(("eff_realms", sh["eff_realms"] >= BANDS["min_eff_realms"]))
                if y >= max(200, CONVERGENCE_FROM.get(p, 0)):
                    checks.append(("top_share", sh["top_share"] <= BANDS["max_top_share"]))
                if y >= 100:
                    checks.append(("market_glut", r["glut_share"] <= BANDS["max_glut_share"]))
                    checks.append(("tools_at_floor", r["tool_floor_share"] <= BANDS["max_tool_floor_share"]))
                if y >= 50:
                    checks.append(("realms", sh["realms"] >= BANDS["min_realms"]))
                    checks.append(("pop", r["pop"] >= BANDS["min_pop_ratio"] * max(1, base[cps[0]]["pop"])))
                    checks.append(("conflicts", per_century >= BANDS["min_conflicts_per_century"]))
                if y > 50 and first_rate:
                    checks.append(("event_rate", rate >= BANDS["min_event_rate_ratio"] * first_rate))
                for name, ok in checks:
                    if not ok:
                        miss.setdefault(name, set()).add(s)
                prev, prev_y = r, y
        y100 = [r for r in rows if r["year"] == 100]
        if y100:
            reach = [max(r["butterfly_map"], r["butterfly_ruler"]) for r in y100]
            if sum(1 for x in reach if x >= BANDS["butterfly_min_reach"]) * 2 < len(reach):
                miss.setdefault("butterfly_powerless", set()).update(seeds)
            for who in STANDING_PROBES:
                preach = [max(r[who + "_map"], r[who + "_ruler"]) for r in y100]
                if sum(1 for x in preach if x >= BANDS["butterfly_min_reach"]) * 2 < len(preach):
                    miss.setdefault(who + "_powerless", set()).update(seeds)
            if statistics.median(r["butterfly_pop"] for r in y100) > BANDS["butterfly_max_pop"]:
                miss.setdefault("butterfly_blowup_pop", set()).update(seeds)
            for stat, floor in (("eff_realms", 0.25), ("top_share", 0.05), ("pop", 0.0)):
                base_v = [r[stat] for r in y100]
                sd = statistics.pstdev(base_v) if len(base_v) > 1 else 0.0
                if stat == "pop":
                    floor = 0.05 * statistics.mean(base_v)
                for pr in PROBES:
                    shift = abs(statistics.mean(r["probe_" + pr][stat] for r in y100) - statistics.mean(base_v))
                    se = max(sd, floor) * (2.0 / len(base_v)) ** 0.5
                    if shift > BANDS["butterfly_max_shift_se"] * se:
                        miss.setdefault("butterfly_blowup_%s_%s" % (pr, stat), set()).update(seeds)
        report[p] = rows
        misses[p] = {k: sorted(v) for k, v in miss.items() if len(v) > BANDS["seed_tolerance"]}
    lines = ["# World vitality soak (`tools/world_vitality/world_vitality.py`)", "",
             "Bands: `docs/VISION.md` section 4.2. Small causes at year 5: %s. Seeds %s. Knobs: %s. A preset fails a band when more than %d seed(s) miss it." % (", ".join("%s `%s`" % (k, " ".join(v)) for k, v in PROBES.items()), seeds, ", ".join("`%s`" % k for k in SETS) or "defaults", BANDS["seed_tolerance"]), "",
             "| Preset | Year | Realms (median) | Effective realms (min / median) | Top share (median / max) | Pop vs y10 (min) | Events/yr (median) | Conflicts/century (min) | Small cause: rulers changed (median) | Small cause: realm map moved (median / max) | Small cause: pop / eff. realms / top share moved (median) | Glutted prices (median / max) | Tools at the floor (median) | Player's year: rulers changed / realm map moved / pop moved (median) | Ruler's year: same (median) |",
             "| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |"]
    for p in presets:
        rows = report[p]
        for y in cps:
            ys = [r for r in rows if r["year"] == y]
            p10 = {r["seed"]: r["pop"] for r in rows if r["year"] == cps[0]}
            bm = [r.get("butterfly_map") for r in ys if "butterfly_map" in r]
            bp = [r.get("butterfly_pop") for r in ys if "butterfly_pop" in r]
            be = [r.get("butterfly_eff") for r in ys if "butterfly_eff" in r]
            bt = [r.get("butterfly_top") for r in ys if "butterfly_top" in r]
            br = [r.get("butterfly_ruler") for r in ys if "butterfly_ruler" in r]
            def _reach(who: str) -> str:
                a_ = [r[who + "_ruler"] for r in ys if who + "_ruler" in r]
                b_ = [r[who + "_map"] for r in ys if who + "_map" in r]
                c_ = [r[who + "_pop"] for r in ys if who + "_pop" in r]
                return ("%.2f / %.2f / %.2f" % (statistics.median(a_), statistics.median(b_), statistics.median(c_))) if a_ else "-"
            lines.append("| `%s` | %d | %g | %.2f / %.2f | %.2f / %.2f | %.2f | %.0f | %.1f | %s | %s | %s | %.2f / %.2f | %.2f | %s | %s |" % (
                p, y, statistics.median(r["realms"] for r in ys), min(r["eff_realms"] for r in ys), statistics.median(r["eff_realms"] for r in ys),
                statistics.median(r["top_share"] for r in ys), max(r["top_share"] for r in ys),
                min(r["pop"] / max(1, p10[r["seed"]]) for r in ys), statistics.median(r["event_rate"] for r in ys),
                min(r["conflicts_per_century"] for r in ys), ("%.2f" % statistics.median(br)) if br else "-",
                ("%.2f / %.2f" % (statistics.median(bm), max(bm))) if bm else "-", ("%.2f / %.2f / %.2f" % (statistics.median(bp), statistics.median(be), statistics.median(bt))) if bp else "-",
                statistics.median(r["glut_share"] for r in ys), max(r["glut_share"] for r in ys), statistics.median(r["tool_floor_share"] for r in ys),
                _reach("player"), _reach("ruler")))
    lines += ["", "## Verdict", ""]
    bad = 0
    for p in presets:
        if misses[p]:
            bad += 1
            lines.append("- `%s`: **MISSES** %s" % (p, "; ".join("%s (seeds %s)" % (k, v) for k, v in sorted(misses[p].items()))))
        else:
            lines.append("- `%s`: within every band" % p)
    txt = "\n".join(lines) + "\n"
    print(txt)
    if a.out:
        with open(a.out, "w", encoding="utf-8", newline="\n") as fh:
            fh.write(txt)
    if a.json:
        with open(a.json, "w", encoding="utf-8", newline="\n") as fh:
            json.dump({"bands": BANDS, "report": report, "misses": misses}, fh, indent=1)
    return 1 if (a.strict and bad) else 0


if __name__ == "__main__":
    sys.exit(main())
