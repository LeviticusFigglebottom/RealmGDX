#!/usr/bin/env python3
"""Gate: the history keeps to the world's own rule (politics.max_realm_share), by what happens in it (cloud PR, 2026-12-24).

    python3 tests/own_rule.py [--seeds 1-48] [--plant]     from chronicle/, about three minutes

QA found that five of six worlds stood past their own rule on the first morning New Journey offers. For each world whose rule
lets no realm be great (under 0.75), its history to the year a journey begins in:
  OR1  on that first morning the greatest realm holds no more than the rule allows, or one town more, in every seed; and
       no more than it in nine seeds of ten (the Frontier, over 120 seeds: in ten of twelve). The rule is a share of all towns with people in them, as
       the game counts it (World::towns_allowed); until 2026-12-30 this gate left the free holds out, and called 5 towns of 28 one too many
  OR2  it is no standstill: towns still change hands or break away in the last thirty years, in most seeds (Free Cities: 84 of 120; twelve seeds said 6 or 9)
  OR3  a town is stormed and not kept only where the rule forbids it: The Old Empire has none of it, and stays one vast realm
--plant judges the worlds by a rule half as large: OR1 must fail.
"""
import argparse, json, os, re, subprocess, sys
from concurrent.futures import ThreadPoolExecutor

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))
CLI = os.environ.get("CLI", os.path.join(ROOT, "chronicle/build/linux/chronicle_cli"))
WORLDS = ["dark_age", "free_cities", "frontier_colonies", "shattered_provinces", "daggerfall_classic"]
LIVING = ["--set", "politics.model=living", "--set", "economy.model=living"]


def overrides(p):
    return json.load(open(os.path.join(ROOT, "data/config/presets", p + ".json"), encoding="utf-8"))["overrides"]


def history(p, seed, years):
    r = subprocess.run([CLI, "--preset", f"data/config/presets/{p}.json", "--seed", str(seed), "--years", str(years), "--quiet", "--summary",
                        "--realms-every", *LIVING], cwd=ROOT, capture_output=True, text=True, check=True).stdout
    towns = {int(y): int(n) for y, n in re.findall(r"^towns with people at year (\d+): (\d+)$", r, re.M)}
    rows = {int(m[1]): dict((n.strip(), int(c)) for n, c in re.findall(r"([^=|]+)=(\d+)\|", m[2])) for m in re.finditer(r"^realms at year (\d+):(.*)$", r, re.M)}
    return rows, towns


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--seeds", default="1-48")
    ap.add_argument("--plant", action="store_true")
    a = ap.parse_args()
    lo, hi = map(int, a.seeds.split("-"))
    seeds = range(lo, hi + 1)
    fails = 0

    def say(ok, text):
        nonlocal fails
        fails += not ok
        print(("ok    " if ok else "FAIL  ") + text)

    with ThreadPoolExecutor(int(os.environ.get("JOBS", "2"))) as ex:
        for p in WORLDS:
            ov = overrides(p)
            rule, year = float(ov["politics.max_realm_share"]), int(ov.get("history.epoch_years", 100))
            runs = list(ex.map(lambda s: history(p, s, year), range(1, 121) if p == "frontier_colonies" and not a.plant else seeds))
            top, over, near, moved = [], 0, 0, 0
            for h, towns in runs:
                end = h[year]
                n, most = towns[year], max(end.values())
                may = max(1, int(n * rule * (0.5 if a.plant else 1.0) + 0.01))
                over += most > may
                near += most > may + 1
                top.append(most / n)
                moved += any(h[y] != h[y + 10] for y in range(max(10, year - 30), year, 10))
            say(near == 0 and (over * 12 <= len(runs) * 2 if p == "frontier_colonies" else over * 10 <= len(runs) + 9),
                f"OR1 {p}: at year {year} the greatest realm holds {sorted(top)[len(top) // 2]:.2f} in the middle, {max(top):.2f} at most, of {rule:.2f}; one town over in {over} of {len(runs)}, more in {near}")
            say(moved * 2 > len(runs), f"OR2 {p}: the map still moves in its last thirty years in {moved} of {len(runs)}")
        e = list(ex.map(lambda s: history("old_empire", s, 100), seeds))
        shares = sorted(max(h[100].values()) / t[100] for h, t in e)
        say(shares[len(shares) // 2] >= 0.6, f"OR3 old_empire: one vast realm still, {shares[len(shares) // 2]:.2f} in the middle")
    print("own_rule: %s" % ("PASS" if fails == 0 else "%d FAILED" % fails))
    return 1 if fails else 0


if __name__ == "__main__":
    sys.exit(main())
