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
  python3 tools/world_vitality/world_vitality.py --player ...    # the same soak while somebody who does nothing lives in the world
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
import threading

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
# A fifth (SIM_CONTRACT §20.12): a player backs a claimant at year 5. The first town's realm's most famous office
# holder is taken over (lord_s1), names the claimant most willing to stand (claimant_s1), wins the most willing of the
# court by persuasion and two gifts of 2000 cp (court_s1), strikes for the seat half a year later, else calls a
# rising, and leaves at year 6. Win or lose (a coup, a crushed plot and its sentences, a betrayal), it is the size of
# a lord's act against a ruler.
CLAIMANT_SCRIPT = """y5 0 join s1 lord_s1
y5+60 0 cmd 1 plot back claimant_s1
y5+1500 0 cmd 2 plot win_persuade court_s1
y5+3000 0 cmd 3 plot win_pay court_s1 2000
y5+4500 0 cmd 4 plot win_persuade court_s1
y5+6000 0 cmd 5 plot win_pay court_s1 2000
y5+262800 0 cmd 6 plot strike
y5+264240 0 cmd 7 plot revolt
y6 0 leave 8
"""
_claimant_path = os.path.join(tempfile.gettempdir(), "world_vitality_claimant.txt")
with open(_claimant_path, "w", encoding="utf-8", newline="\n") as _fh:
    _fh.write(CLAIMANT_SCRIPT)
PROBES["claimant"] = ["--players", _claimant_path]
STANDING_PROBES = ["player", "ruler", "claimant"]
# Big causes (owner direction 2026-12-21: a ruler's choices may make kingdoms rise and fall). A ruler's war is not a
# small cause, so it is not held to the blow-up band (the world's character may move); it is held to the extremes
# instead: with it, the ensemble keeps at least min_eff_realms effective realms and stays under max_top_share at
# year 100, and population moves by no more than butterfly_max_pop. A plot that overturns a ruler (or is crushed) is a
# big cause in the same way.
BIG_PROBES = ["ruler", "claimant"]
# --player: somebody joins at the start, lives in the first town to the end and does nothing. A joined player alone switches on the
# live hazards of the roads, the days of his own town and the elections (World::live_player), which a soak without one never sees.
# He has slot 1, for the probes' own player is slot 0 and leaves at year 6. A player's body does not age, so he is there to the end.
STANDING_SCRIPT = "y0 1 join s1\n"
_RE_STANDING = re.compile(r"^\s+slot 1 person \S+ active\b", re.M)
_RE_LOST = re.compile(r"caravans lost (\d+)")
_RE_PEOPLED = re.compile(r"^towns with people at year \d+: (\d+)$", re.M)


def with_player(probe: str | None) -> list[str]:
    """The arguments of a probe's run (None: the untouched one) with the standing player in the world."""
    args, script = list(PROBES.get(probe, [])), STANDING_SCRIPT
    if args[:1] == ["--players"]:                    # the CLI takes one script: his line goes before the probe's own
        with open(args[1], encoding="utf-8") as fh:
            script += fh.read()
        args = []
    path = os.path.join(tempfile.gettempdir(), "world_vitality_with_player_%s_%d.txt" % (probe or "base", os.getpid()))
    if not os.path.exists(path):
        with open(path + ".%d" % threading.get_ident(), "w", encoding="utf-8", newline="\n") as fh:
            fh.write(script)
        os.replace(fh.name, path)
    return args + ["--players", path]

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
    # The ceiling (owner's PC lead, 2026-12-22): up to year 10, while a journey opens, at most two prices in five stand at
    # the ceiling; from year 100 at most a quarter, and no good stands there in more than half the towns.
    "max_opening_ceiling_share": 0.4,
    "max_ceiling_share": 0.25,
    "max_good_ceiling_share": 0.5,
}
GLUT_RATIO = 0.6
FLOOR_RATIO = 0.3
# The ceiling, the floor's other side: the share of (town, good) prices at or over CEILING_RATIO of the good's base
# (economy.price_band's ceiling is 4x), and per good the share of towns there. A want the whole world shares moves no
# caravan and makes every town alike. The opening years, in which a journey begins, are looked at too (OPENING).
CEILING_RATIO = 3.7
OPENING = [2, 6]              # years looked at for the ceiling only, besides the checkpoints
# A preset whose premise is a dominant realm (an old empire's first century) starts the convergence bands later.
CONVERGENCE_FROM = {"old_empire": 200}

_RE_HEAD = re.compile(r"population (\d+), notables (\d+).*?events (\d+): wars (\d+).*?realms fallen (\d+).*?successions (\d+)")
# Owner direction 2026-12-21: kingdoms rise and fall, rulers are overturned, economies fail and prosper. The summary's
# counts of those turns (cumulative to the run's year) feed the "Rise and fall" table.
_RE_TURNS = re.compile(r"mutinies (\d+) \(recognised (\d+)\), captures (\d+).*?annexations (\d+).*?plots revealed (\d+).*?famines (\d+), fires (\d+) \(great \d+, rebuilt (\d+), sacks (\d+)\)")
_RE_PRICE = re.compile(r"^\s*\[\d+\]\s+(\S+)\s+\([^)]+\)\s+base=([\d.]+)\s+price=([\d.]+)\s")
_RE_DECADE = re.compile(r"^realms at year (\d+):(.*)$")
_RE_REALM = re.compile(r"^\s{2}(.+?)\s{2,}settlements\s+(\d+)\s+pop\s+(\d+).*?ruler\s+(.+?)\s*$")


SETS: list[str] = []          # --set key=value knobs for every run (e.g. world.generator=v2)


def run_cli(cli: str, root: str, preset: str, seed: int, years: int, probe: str | None, player: bool = False) -> dict:
    cmd = [cli, "--preset", os.path.join(root, "data/config/presets", preset + ".json"), "--seed", str(seed),
           "--years", str(years), "--quiet", "--summary", "--prices", "all", "--threads", "2"]
    for kv in SETS:
        cmd += ["--set", kv]
    if player:
        cmd += with_player(probe)
    elif probe:
        cmd += PROBES[probe]
    if not probe:
        cmd += ["--realms-every"]       # per-decade realm sizes for the per-realm rise measure (output only)
    cp = subprocess.run(cmd, capture_output=True, text=True, timeout=1800)
    if cp.returncode != 0 or "--- summary at year" not in cp.stdout:
        raise RuntimeError("chronicle_cli failed (%d): %s" % (cp.returncode, " ".join(cmd)))
    out = cp.stdout
    if player and not _RE_STANDING.search(out):
        raise RuntimeError("--player: nobody was in the world at the end: " + " ".join(cmd))
    rec = {"pop": 0, "events": 0, "wars": 0, "fallen": 0, "successions": 0, "realms": {}, "rulers": {}, "decades": {}}
    pairs = glut = towns_tools = floor_tools = 0
    dear: dict = {}
    for ln in out.splitlines():
        dm = _RE_DECADE.match(ln)
        if dm:
            sizes = {}
            for part in dm[2].split("|"):
                name, eq, n = part.strip().rpartition("=")
                if eq and name:
                    sizes[name] = sizes.get(name, 0) + int(n)
            rec["decades"][int(dm[1])] = sizes
            continue
        pm = _RE_PRICE.match(ln)
        if pm:
            ratio = float(pm[3]) / max(1e-9, float(pm[2]))
            pairs += 1
            glut += ratio < GLUT_RATIO
            d = dear.setdefault(pm[1], [0, 0])
            d[0] += ratio >= CEILING_RATIO
            d[1] += 1
            if pm[1] == "tools_weapons":
                towns_tools += 1
                floor_tools += ratio <= FLOOR_RATIO
            continue
        m = _RE_HEAD.search(ln)
        if m:
            rec.update(pop=int(m[1]), events=int(m[3]), wars=int(m[4]), fallen=int(m[5]), successions=int(m[6]))
            t = _RE_TURNS.search(ln)
            if t:
                rec["turns"] = {"mutinies": int(t[1]), "breakaways": int(t[2]), "captures": int(t[3]), "annexations": int(t[4]),
                                "plots": int(t[5]), "famines": int(t[6]), "fires": int(t[7]), "rebuilt": int(t[8]), "sacks": int(t[9])}
            continue
        r = _RE_REALM.match(ln)
        if r and int(r[2]) > 0:
            rec["realms"][r[1].strip()] = int(r[2])
            rec["rulers"][r[1].strip()] = r[4]
    lost, peopled = _RE_LOST.search(out), _RE_PEOPLED.findall(out)
    rec["lost"], rec["peopled"] = int(lost[1]) if lost else 0, int(peopled[-1]) if peopled else 0
    rec["glut_share"] = glut / pairs if pairs else 0.0
    rec["ceiling_share"] = sum(d[0] for d in dear.values()) / pairs if pairs else 0.0
    rec["ceiling_by_good"] = {g: d[0] / d[1] for g, d in dear.items()}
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


# Per-realm rise (2026-12-21, cloud R). The world-level "One rose" column reads only the world's top share at the
# checkpoints, so it cannot fire when the realm that rises replaces a larger one (a 3-realm world, or an old empire
# whose provinces take over). The per-realm measure follows each realm by name through every decade of the run
# (chronicle_cli --realms-every, the same run as the year-300 checkpoint, so no extra simulation): a realm ROSE when it
# held settlements but under RISE_FROM of all held settlements at some decade and over RISE_TO at RISE_HOLD
# consecutive later decades (dominance held for at least ten years, so a one-decade flash does not count). Denser
# checkpoints (every decade instead of 10/50/100/200/300) are used for this table only; they see a rise that peaks
# and falls between two checkpoints, which is still a rise the world lived through.
#   "Rose to the top" is the looser reading: under RISE_FROM at some decade, later the single largest realm (also
# for RISE_HOLD decades running).
# A preset has ENOUGH REALMS for the rise target when its median realm count at year 10 is at least RISE_MIN_REALMS:
# with four or more realms an even split gives each at most a quarter, so "under a quarter" is an ordinary realm and
# "over 0.4" is a real climb to dominance; with three, an even split is a third and a realm under a quarter is already
# a marked underdog that has to more than double against only two rivals (reported, not held to the target).
# Where the world's own rule lets no realm hold 0.4 (politics.max_realm_share under 0.75: Params::bounded, 2026-12-24) a rise is
# measured against that rule: to over RISE_CAP of what is allowed, from under the same five eighths of it (rise_marks).
RISE_FROM = 0.25
RISE_TO = 0.4
RISE_CAP = 0.8
RISE_HOLD = 2
RISE_MIN_REALMS = 4
RISE_TARGET = (0.25, 0.5)        # owner's brief: a rise in roughly a quarter to a half of runs
ROOT_DIR = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
RISE_RESULTS: dict = {}          # preset -> (runs with a rise, runs, enough realms); filled by rise_and_fall


def rise_verdict(presets: list) -> list:
    """One line per preset: the per-realm rise against RISE_TARGET (reported, not a band: it does not fail --strict)."""
    out = ["", "Rise target (a small realm rose in %d%% to %d%% of runs; presets with enough realms):" % (RISE_TARGET[0] * 100, RISE_TARGET[1] * 100), ""]
    for p in presets:
        if p not in RISE_RESULTS:
            continue
        n, runs, enough = RISE_RESULTS[p]
        share = n / max(1, runs)
        state = ("met" if RISE_TARGET[0] <= share <= RISE_TARGET[1] else ("over" if share > RISE_TARGET[1] else "under")) if enough else "not held (too few realms)"
        out.append("- `%s`: %d of %d, %s" % (p, n, runs, state))
    return out


def rise_marks(cap: float) -> tuple:
    """(from, to): the shares of a rise in a world whose politics.max_realm_share is `cap`."""
    if cap >= 0.75:
        return RISE_FROM, RISE_TO
    to = min(RISE_TO, RISE_CAP * cap)
    return to * RISE_FROM / RISE_TO, to


def realm_cap(root: str, preset: str) -> float:
    """The preset's politics.max_realm_share (0.85, the schema's, where it names none)."""
    try:
        with open(os.path.join(root, "data/config/presets", preset + ".json"), encoding="utf-8") as fh:
            return float(json.load(fh).get("overrides", {}).get("politics.max_realm_share", 0.85))
    except OSError:
        return 0.85


def realm_rises(decades: dict, hold: int = RISE_HOLD, marks: tuple = (RISE_FROM, RISE_TO)) -> tuple:
    """(rose, rose_to_top, names that rose) for one run's {year: {realm: settlements}}; the later share must hold for
    `hold` consecutive decades. `marks`: (from, to), see rise_marks."""
    years = sorted(decades, key=int)
    shares = []
    for y in years:
        tot = sum(decades[y].values()) or 1
        shares.append({n: c / tot for n, c in decades[y].items() if c > 0})
    rose, top, names = False, False, []
    for i, sh in enumerate(shares):
        for n, v in sh.items():
            if v >= marks[0]:
                continue
            later = shares[i + 1:]
            if any(all(s.get(n, 0.0) > marks[1] for s in later[k:k + hold]) and k + hold <= len(later) for k in range(len(later))):
                rose = True
                if n not in names:
                    names.append(n)
            def _top(s: dict) -> bool:
                return bool(s) and s.get(n, 0.0) == max(s.values()) and sum(1 for x in s.values() if x == s.get(n, 0.0)) == 1
            if any(all(_top(s) for s in later[k:k + hold]) and k + hold <= len(later) for k in range(len(later))):
                top = True
    return rose, top, names


def rise_and_fall(report: dict, presets: list, cps: list) -> list:
    """Owner direction 2026-12-21: the bands hold the long run, not every moment. Per preset over its seeds: how often a
    great realm broke (its share of towns fell by a quarter or more between two checkpoints), how often one rose (from
    under a quarter to over 0.4), the realm count's swing, the population's swing, and the summary's turns by the last
    checkpoint (median per run): wars, realms fallen, towns captured, breakaway realms, successions, plots revealed,
    famines, fires and the share rebuilt."""
    out = ["", "## Rise and fall", "",
           "Seeds in which a great realm broke (share of towns down 0.25+ between checkpoints) / one rose (from under 0.25 to over 0.4); realm count swing (median of max - min); population swing (median of max / min); then by year %d, the median run's wars, realms fallen, towns captured, breakaway realms, successions, plots revealed, famines, fires and the share of fire-burned streets rebuilt." % cps[-1], "",
           "One rose (realm) follows each realm by name through every decade: it held settlements but under %.2f of them at some decade and over %.2f at %d decades running later; rose to the top: under %.2f, later the single largest realm (%d decades running). Presets with enough realms (median realms at year %d >= %d) aim for a rise in %d%% to %d%% of runs (`world_vitality.py` RISE_*). Where `politics.max_realm_share` lets no realm hold %.2f, both marks shrink with it: over %.1f of what it allows, from under five eighths of that." % (RISE_FROM, RISE_TO, RISE_HOLD, RISE_FROM, RISE_HOLD, cps[0], RISE_MIN_REALMS, RISE_TARGET[0] * 100, RISE_TARGET[1] * 100, RISE_TO, RISE_CAP), "",
           "| Preset | Great realm broke | One rose | One rose (realm) | Rose to the top | Enough realms | Realm count swing | Pop swing | Wars | Realms fallen | Towns captured | Breakaways | Successions | Plots revealed | Famines | Fires (rebuilt) |",
           "| --- | ---: | ---: | ---: | ---: | :---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |"]
    for p in presets:
        rows = report[p]
        seeds = sorted({r["seed"] for r in rows})
        broke = rose = rrose = rtop = 0
        have_dec = False
        swings, pops = [], []
        for s in seeds:
            rs = sorted((r for r in rows if r["seed"] == s), key=lambda r: r["year"])
            tops = [r["top_share"] for r in rs]
            if any(tops[i] - tops[j] >= 0.25 for i in range(len(tops)) for j in range(i + 1, len(tops))):
                broke += 1
            if any(tops[i] < 0.25 and tops[j] > 0.4 for i in range(len(tops)) for j in range(i + 1, len(tops))):
                rose += 1
            dec = rs[-1].get("decades") or {}
            if dec:
                have_dec = True
                a_, b_, _ = realm_rises(dec, marks=rise_marks(realm_cap(ROOT_DIR, p)))
                rrose += a_
                rtop += b_
            swings.append(max(r["realms"] for r in rs) - min(r["realms"] for r in rs))
            pops.append(max(r["pop"] for r in rs) / max(1, min(r["pop"] for r in rs)))
        last = [r for r in rows if r["year"] == cps[-1]]
        def med(key: str) -> str:
            v = [r[key] for r in last if key in r]
            return "%g" % statistics.median(v) if v else "-"
        def tmed(key: str) -> str:
            v = [r["turns"][key] for r in last if r.get("turns")]
            return "%g" % statistics.median(v) if v else "-"
        fires = [r["turns"] for r in last if r.get("turns")]
        reb = ("%s (%.0f%%)" % (tmed("fires"), 100.0 * sum(t["rebuilt"] for t in fires) / max(1, sum(t["fires"] for t in fires)))) if fires else "-"
        first = [r["realms"] for r in rows if r["year"] == cps[0]]
        enough = bool(first) and statistics.median(first) >= RISE_MIN_REALMS
        if have_dec:
            RISE_RESULTS[p] = (rrose, len(seeds), enough)
        out.append("| `%s` | %d of %d | %d of %d | %s | %s | %s | %g | %.2f | %s | %s | %s | %s | %s | %s | %s | %s |" % (
            p, broke, len(seeds), rose, len(seeds), ("%d of %d" % (rrose, len(seeds))) if have_dec else "-",
            ("%d of %d" % (rtop, len(seeds))) if have_dec else "-", "yes" if enough else "no", statistics.median(swings), statistics.median(pops),
            med("wars"), med("fallen"), tmed("captures"), tmed("breakaways"), med("successions"), tmed("plots"), tmed("famines"), reb))
    return out


def ceiling_checks(year: int, share: float, by_good: dict) -> list:
    """[(band, held)] for one run's prices at the ceiling at `year`."""
    if year <= 10:
        return [("opening_ceiling", share <= BANDS["max_opening_ceiling_share"])]
    if year < 100:
        return []
    return [("market_ceiling", share <= BANDS["max_ceiling_share"]),
            ("good_at_ceiling", max(by_good.values(), default=0.0) <= BANDS["max_good_ceiling_share"])]


def ceiling(report: dict, presets: list, cps: list) -> list:
    """The ceiling table: prices at or over CEILING_RATIO of the base, against the bands of ceiling_checks."""
    goods = sorted({g for p in presets for r in report[p] for g in r.get("ceiling_by_good", {})})
    out = ["", "## The ceiling", "",
           "Share of all (town, good) prices at %.1f times the good's base or more (the ceiling is economy.price_band), median and worst seed; then, for each good, the share of towns there (mean over seeds). Bands: at most %.2f up to year 10, %.2f from year 100, and no good in more than %.2f of the towns from year 100." % (CEILING_RATIO, BANDS["max_opening_ceiling_share"], BANDS["max_ceiling_share"], BANDS["max_good_ceiling_share"]), "",
           "| Preset | Year | At the ceiling (median / max) | Seeds over a band | " + " | ".join(goods) + " |",
           "| --- | ---: | ---: | ---: |" + " ---: |" * len(goods)]
    for p in presets:
        for y in sorted({r["year"] for r in report[p]} | set(cps)):
            ys = [r for r in report[p] if r["year"] == y and "ceiling_share" in r]
            if not ys:
                continue
            med = statistics.median(r["ceiling_share"] for r in ys)
            out.append("| `%s` | %d | %.2f / %.2f | %d | %s |" % (p, y, med, max(r["ceiling_share"] for r in ys), sum(1 for r in ys if not all(ok for _, ok in ceiling_checks(y, r["ceiling_share"], r["ceiling_by_good"]))),
                       " | ".join("%.2f" % statistics.mean(r["ceiling_by_good"].get(g, 0.0) for r in ys) for g in goods)))
    return out


def toll(pairs: dict, presets: list, year: int) -> list:
    """--player: what the standing player's world has by `year` beside the same seed's without him. pairs: {preset: [(without, with)]}.
    Raises when no figure of any world differs: then he never reached the world, and the soak above it was the old one."""
    def fig(r: dict) -> list:
        return [r["turns"].get("famines", 0), r["lost"], r["peopled"], r["pop"]]
    if all(fig(a) == fig(b) for p in presets for a, b in pairs[p]):
        raise RuntimeError("--player changed nothing: the worlds with and without a player are the same")
    out = ["", "## With a player who does nothing", "",
           "Every figure above is of worlds in which somebody joined at the start, lives in the first town and does nothing. Here beside the same seeds without him, sums over the seeds by year %d." % year, "",
           "| Preset | Famines without / with | Caravans lost without / with | Towns with people without / with | People without / with |",
           "| --- | ---: | ---: | ---: | ---: |"]
    for p in presets:
        a, b = ([sum(v) for v in zip(*(fig(pair[i]) for pair in pairs[p]))] for i in (0, 1))
        out.append("| `%s` | %s |" % (p, " | ".join("%d / %d" % x for x in zip(a, b))))
    return out


def render_json(path: str, out: str | None) -> int:
    """Re-renders the Rise and fall table from an earlier --json (rows from before 2026-12-21 lack the turns)."""
    with open(path, encoding="utf-8") as fh:
        d = json.load(fh)
    report = d["report"]
    presets = list(report)
    cps = sorted({r["year"] for p in presets for r in report[p]})
    txt = "\n".join(rise_and_fall(report, presets, cps) + rise_verdict(presets)) + "\n"
    print(txt)
    if out:
        with open(out, "w", encoding="utf-8", newline="\n") as fh:
            fh.write(txt)
    return 0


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
    ap.add_argument("--no-probes", action="store_true", help="base runs only (no small causes); for the Rise and fall table")
    ap.add_argument("--render-json", default=None, help="only re-render the Rise and fall table from an earlier --json")
    ap.add_argument("--player", action="store_true", help="somebody joins at the start of every run and does nothing; adds a table beside the same seeds without him")
    a = ap.parse_args()
    if a.render_json:
        return render_json(a.render_json, a.out)
    SETS[:] = a.set
    presets = [p for p in a.presets.split(",") if p]
    seeds = [int(s) for s in a.seeds.split(",") if s]
    cps = [int(c) for c in a.checkpoints.split(",") if c]
    jobs = []
    for p in presets:
        for s in seeds:
            jobs += [(p, s, y, None) for y in OPENING if y not in cps]
            for y in cps:
                jobs.append((p, s, y, None))
                if y >= 50 and not a.no_probes:
                    for pr in PROBES:
                        jobs.append((p, s, y, pr))
    res: dict = {}
    with concurrent.futures.ThreadPoolExecutor(max_workers=a.jobs) as ex:
        futs = {ex.submit(run_cli, a.cli, a.root, *j, player=a.player): j for j in jobs}
        if a.player:
            futs.update({ex.submit(run_cli, a.cli, a.root, p, s, cps[-1], None): (p, s, "without") for p in presets for s in seeds})
        for f in concurrent.futures.as_completed(futs):
            res[futs[f]] = f.result()
    report: dict = {}
    opening: dict = {}           # preset -> rows of the OPENING years (the ceiling only)
    misses: dict = {}
    for p in presets:
        rows = []
        miss = {}
        for s in seeds:
            base = {y: res[(p, s, y, None)] for y in cps}
            for y in OPENING:
                if y in cps:
                    continue
                r = res[(p, s, y, None)]
                opening.setdefault(p, []).append({"seed": s, "year": y, "ceiling_share": r["ceiling_share"], "ceiling_by_good": r["ceiling_by_good"]})
                for name, ok in ceiling_checks(y, r["ceiling_share"], r["ceiling_by_good"]):
                    if not ok:
                        miss.setdefault(name, set()).add(s)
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
                       "glut_share": r["glut_share"], "tool_floor_share": r["tool_floor_share"],
                       "ceiling_share": r["ceiling_share"], "ceiling_by_good": r["ceiling_by_good"],
                       "wars": r["wars"], "fallen": r["fallen"], "successions": r["successions"], "turns": r.get("turns", {}),
                       "realm_sizes": dict(r["realms"])}
                if y == cps[-1]:
                    row["decades"] = {str(k): v for k, v in r.get("decades", {}).items()}
                if y >= 50 and not a.no_probes:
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
                checks += ceiling_checks(y, r["ceiling_share"], r["ceiling_by_good"])
                if y > 50 and first_rate:
                    checks.append(("event_rate", rate >= BANDS["min_event_rate_ratio"] * first_rate))
                for name, ok in checks:
                    if not ok:
                        miss.setdefault(name, set()).add(s)
                prev, prev_y = r, y
        y100 = [r for r in rows if r["year"] == 100]
        if y100 and not a.no_probes:
            reach = [max(r["butterfly_map"], r["butterfly_ruler"]) for r in y100]
            if sum(1 for x in reach if x >= BANDS["butterfly_min_reach"]) * 2 < len(reach):
                miss.setdefault("butterfly_powerless", set()).update(seeds)
            for who in STANDING_PROBES:
                preach = [max(r[who + "_map"], r[who + "_ruler"]) for r in y100]
                if sum(1 for x in preach if x >= BANDS["butterfly_min_reach"]) * 2 < len(preach):
                    miss.setdefault(who + "_powerless", set()).update(seeds)
            for pr in BIG_PROBES:
                big = [r["probe_" + pr] for r in y100]
                if statistics.mean(x["eff_realms"] for x in big) < BANDS["min_eff_realms"] and p not in CONVERGENCE_FROM:
                    miss.setdefault("big_cause_converges_%s" % pr, set()).update(seeds)
                if statistics.mean(x["top_share"] for x in big) > BANDS["max_top_share"] and p not in CONVERGENCE_FROM:
                    miss.setdefault("big_cause_one_realm_%s" % pr, set()).update(seeds)
                if statistics.median(abs(x["pop"] - r["pop"]) / max(1, r["pop"]) for x, r in zip(big, y100)) > BANDS["butterfly_max_pop"]:
                    miss.setdefault("big_cause_blowup_pop_%s" % pr, set()).update(seeds)
            if statistics.median(r["butterfly_pop"] for r in y100) > BANDS["butterfly_max_pop"]:
                miss.setdefault("butterfly_blowup_pop", set()).update(seeds)
            for stat, floor in (("eff_realms", 0.25), ("top_share", 0.05), ("pop", 0.0)):
                base_v = [r[stat] for r in y100]
                sd = statistics.pstdev(base_v) if len(base_v) > 1 else 0.0
                if stat == "pop":
                    floor = 0.05 * statistics.mean(base_v)
                for pr in PROBES:
                    if pr in BIG_PROBES:
                        continue
                    shift = abs(statistics.mean(r["probe_" + pr][stat] for r in y100) - statistics.mean(base_v))
                    se = max(sd, floor) * (2.0 / len(base_v)) ** 0.5
                    if shift > BANDS["butterfly_max_shift_se"] * se:
                        miss.setdefault("butterfly_blowup_%s_%s" % (pr, stat), set()).update(seeds)
        report[p] = rows
        misses[p] = {k: sorted(v) for k, v in miss.items() if len(v) > BANDS["seed_tolerance"]}
    lines = ["# World vitality soak (`tools/world_vitality/world_vitality.py`)", "",
             "Bands: `docs/VISION.md` section 4.2. Small causes at year 5: %s. Seeds %s. Knobs: %s. A preset fails a band when more than %d seed(s) miss it." % (", ".join("%s `%s`" % (k, " ".join(v)) for k, v in PROBES.items()), seeds, ", ".join("`%s`" % k for k in SETS) or "defaults", BANDS["seed_tolerance"]), "",
             "| Preset | Year | Realms (median) | Effective realms (min / median) | Top share (median / max) | Pop vs y10 (min) | Events/yr (median) | Conflicts/century (min) | Small cause: rulers changed (median) | Small cause: realm map moved (median / max) | Small cause: pop / eff. realms / top share moved (median) | Glutted prices (median / max) | Tools at the floor (median) | Player's year: rulers changed / realm map moved / pop moved (median) | Ruler's year: same (median) | Claimant's year: same (median) |",
             "| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |"]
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
            lines.append("| `%s` | %d | %g | %.2f / %.2f | %.2f / %.2f | %.2f | %.0f | %.1f | %s | %s | %s | %.2f / %.2f | %.2f | %s | %s | %s |" % (
                p, y, statistics.median(r["realms"] for r in ys), min(r["eff_realms"] for r in ys), statistics.median(r["eff_realms"] for r in ys),
                statistics.median(r["top_share"] for r in ys), max(r["top_share"] for r in ys),
                min(r["pop"] / max(1, p10[r["seed"]]) for r in ys), statistics.median(r["event_rate"] for r in ys),
                min(r["conflicts_per_century"] for r in ys), ("%.2f" % statistics.median(br)) if br else "-",
                ("%.2f / %.2f" % (statistics.median(bm), max(bm))) if bm else "-", ("%.2f / %.2f / %.2f" % (statistics.median(bp), statistics.median(be), statistics.median(bt))) if bp else "-",
                statistics.median(r["glut_share"] for r in ys), max(r["glut_share"] for r in ys), statistics.median(r["tool_floor_share"] for r in ys),
                _reach("player"), _reach("ruler"), _reach("claimant")))
    lines += ceiling({p: opening.get(p, []) + report[p] for p in presets}, presets, cps)
    lines += rise_and_fall(report, presets, cps)
    if a.player:
        pairs = {p: [(res[(p, s, "without")], res[(p, s, cps[-1], None)]) for s in seeds] for p in presets}
        lines += toll(pairs, presets, cps[-1])
    lines += ["", "## Verdict", ""]
    bad = 0
    for p in presets:
        if misses[p]:
            bad += 1
            lines.append("- `%s`: **MISSES** %s" % (p, "; ".join("%s (seeds %s)" % (k, v) for k, v in sorted(misses[p].items()))))
        else:
            lines.append("- `%s`: within every band" % p)
    lines += rise_verdict(presets)
    txt = "\n".join(lines) + "\n"
    print(txt)
    if a.out:
        with open(a.out, "w", encoding="utf-8", newline="\n") as fh:
            fh.write(txt)
    if a.json:
        with open(a.json, "w", encoding="utf-8", newline="\n") as fh:
            d = {"bands": BANDS, "report": report, "opening": opening, "misses": misses}
            if a.player:
                d["player"] = {p: [[{k: r[k] for k in ("pop", "lost", "peopled", "turns")} for r in pair] for pair in pairs[p]] for p in presets}
            json.dump(d, fh, indent=1)
    return 1 if (a.strict and bad) else 0


if __name__ == "__main__":
    sys.exit(main())
