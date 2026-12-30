#!/usr/bin/env python3
"""Gauge: breadth. What a seed really puts within a player's reach, in each world preset, and how much two worlds differ.

    python3 tools/gauges/breadth.py                          six presets and ten seeds, as shipped (15 worlds)
    python3 tools/gauges/breadth.py --quick                  six presets, seed 1, as shipped
    python3 tools/gauges/breadth.py --wide                   the same worlds in the wide country beside it (REALM_COUNTRY=wide; long)
    python3 tools/gauges/breadth.py --jobs 2                 two Godots at once (some 4 GB each)
    python3 tools/gauges/breadth.py --keep DIR               keep each world's JSON in DIR and use those already there
    python3 tools/gauges/breadth.py --self-test              the planted faults (about six minutes)

Each world is a real New Journey booted headless in its own process and save folder (game/tests/gauges/breadth_probe.gd):
some minutes each, most of it the boot. As shipped is the near country, with no switch set, as every player has it. Three counts per kind of thing: declared in
the game's tables / present in this running world / in reach of the player with the switches of that run. Exit 1 for
faults (a kind of thing nobody can reach, worlds that are the same under another name); the tables are always printed.
GODOT names the Godot command (default: godot on the PATH, else the cloud toolchain's).
"""
import argparse
import collections
import concurrent.futures
import itertools
import json
import math
import os
import re
import shutil
import statistics
import subprocess
import sys
import tempfile

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
PRESETS = ["old_empire", "dark_age", "free_cities", "frontier_colonies", "shattered_provinces", "daggerfall_classic"]
CATS = ["board quests", "great quest lines", "quarrels and needs", "world events", "news told", "dungeon kinds", "dungeon sizes",
        "bosses", "foes", "villains", "settlement kinds", "peoples", "governments", "ranks", "rank verbs",
        "offices held by others", "crimes", "shops and trades", "crafts", "land work", "written spells",
        "spells of his own making", "places of interest", "road encounters"]
NO_FAULT = {"news told"}                       # a list with no declared total
SAME, RENAMED = 0.02, 0.15                     # difference in kind under which two worlds are one / one under another name


def event_names():
    """Chronicle event kind number -> name, from the enum the running library is built from."""
    src = open(os.path.join(ROOT, "chronicle/src/core_tokens.h"), encoding="utf-8").read()
    body = re.sub(r"//.*", "", re.search(r"enum EventKind[^{]*\{(.*?)\};", src, re.S).group(1))
    out, n = {}, 0
    for tok in (t.strip() for t in body.split(",")):
        if not tok or tok.startswith("EK_COUNT"):
            continue
        name, _, val = (x.strip() for x in tok.partition("="))
        n = int(val) if val else n
        out[n] = name[3:].lower().replace("_", " ")
        n += 1
    out.pop(0, None)
    return out


def godot():
    for g in (os.environ.get("GODOT"), shutil.which("godot"), os.path.expanduser("~/.cache/realmgdx-cloud/godot/godot")):
        if g and os.path.exists(g):
            return g
    sys.exit("breadth: no Godot (set GODOT)")


def world(preset, seed, region, days=30, plant="", keep=None):
    name = f"{preset}_{seed}_{'wide' if region else 'shipped'}{'_' + plant if plant else ''}.json"
    if keep and os.path.exists(os.path.join(keep, name)):
        return json.load(open(os.path.join(keep, name)))
    with tempfile.TemporaryDirectory(prefix="breadth_") as tmp:
        out = os.path.join(tmp, "o.json")
        env = dict(os.environ, XDG_DATA_HOME=tmp, BR_PRESET=preset, BR_SEED=str(seed), BR_DAYS=str(days), BR_OUT=out, BR_PLANT=plant)
        env.pop("REALM_REGION", None)
        env.pop("REALM_COUNTRY", None)
        if region:
            env["REALM_COUNTRY"] = "wide"
        log = os.path.join(tmp, "log")
        with open(log, "w") as f:
            subprocess.run([godot(), "--headless", "--path", os.path.join(ROOT, "game"), "--script", "res://tests/gauges/breadth_probe.gd"],
                           env=env, stdout=f, stderr=subprocess.STDOUT, timeout=5400)
        if not os.path.exists(out):
            sys.exit(f"breadth: {name} gave no answer:\n" + open(log).read()[-3000:])
        d = json.load(open(out))
        d["info"]["script_errors"] = open(log).read().count("SCRIPT ERROR")
    print(f"  {name}: {d['info']['all_ms'] // 1000} s", file=sys.stderr, flush=True)
    names = event_names()
    d["declared"]["world events"] = {n: 1 for n in names.values()}
    for part in ("present", "reach"):
        d[part]["world events"] = {names.get(int(k), k): n for k, n in d[part].get("world events", {}).items()}
    if keep:
        os.makedirs(keep, exist_ok=True)
        json.dump(d, open(os.path.join(keep, name), "w"), indent=0, sort_keys=True)
    return d


# ---------------------------------------------------------------- how far two worlds are apart

def bag(a, b):
    a, b = collections.Counter(a), collections.Counter(b)
    top = sum((a | b).values())
    return 1 - sum((a & b).values()) / top if top else 0.0


def numbers(a, b):
    """Mean over the keys: a factor of two or more apart counts as wholly different."""
    keys = set(a) | set(b)
    return statistics.mean(min(1.0, abs(math.log2((a.get(k, 0) + 1) / (b.get(k, 0) + 1)))) for k in keys) if keys else 0.0


def dims(d):
    """{name: (what kind of thing it is, value, how to compare)}: first what he lives in and does, then what it is called."""
    lk, r = d["look"], d["reach"]
    h = lk["home"]
    kind = {
        "the land he walks": ([lk["land"]], bag),
        "the people of his town": (lk["people"], bag),
        "his town (people, size, rule)": ([h["culture"], h["tier"], h["government"]], bag),
        "towns he can go to": ([f"{t['culture']} {t['tier']}" for t in lk["near"][1:]], bag),
        "shops": (lk["shops"], bag),
        "places of interest": (lk["places"], bag),
        "dungeons to go into": (list(r["dungeon kinds"]), bag),
        "foes": (list(r["foes"]), bag),
        "road encounters": (list(r["road encounters"]), bag),
        "villains, by kind": ([v.split()[0] for v in lk["villains"]], bag),
        "great lines, first day": ([lk.get("story", "").split(":")[0]], bag),
        "first day's offers, by kind": ([o["kind"] for o in lk["offers"]], bag),
        "quarrels of his town": (lk["quarrels"], bag),
        "prices": (lk["prices"], numbers),
        "wars, sieges, famines at arrival": (lk["live"], numbers),
    }
    name = {
        "realm and ruler": ([h["realm"], h["ruler"]], bag),
        "villains' names": (lk["villains"], bag),
        "first day's offers, by title": ([o["title"] for o in lk["offers"]], bag),
        "who brings the first story": ([lk.get("story", "")], bag),
    }
    return kind, name


def apart(a, b):
    ka, na = dims(a)
    kb, nb = dims(b)
    k = {x: f(ka[x][0], kb[x][0]) for x, (_, f) in ka.items()}
    n = {x: f(na[x][0], nb[x][0]) for x, (_, f) in na.items()}
    return k, n


def verdict(k, n):
    mk, mn = statistics.mean(k.values()), statistics.mean(n.values())
    if mk <= SAME and mn <= SAME:
        return "THE SAME WORLD"
    if mk <= RENAMED:
        return "the same world under another name"
    return "different"


# ---------------------------------------------------------------- the report

def pct(x):
    return f"{round(100 * x)}%"


def counts(runs, cat):
    return len(set().union(*(set(d["declared"].get(cat, {})) for d in runs)))


def dead(runs):
    """Kinds of thing no player of these worlds can reach at all, and those that are not even there."""
    out = []
    for c in CATS:
        if c in NO_FAULT:
            continue
        if not any(d["present"].get(c) for d in runs):
            out.append((c, "NOTHING PRESENT"))
        elif not any(d["reach"].get(c) for d in runs):
            out.append((c, "present, nothing in reach"))
    return out


def table_counts(by, presets, on):
    pr = ["| Kind of thing | declared | " + " | ".join(presets) + " |", "|" + " --- |" * (len(presets) + 2)]
    for c in CATS:
        cells = []
        for p in presets:
            off, reg = by[(p, 0)], by.get((p, 1))
            pres = len(off["present"].get(c, {}))
            cell = f"{pres} / {len(off['reach'].get(c, {}))}"
            if on:
                cell = f"{pres} / {len(off['reach'].get(c, {}))} / {len(reg['reach'].get(c, {}))}"
            cells.append(cell)
        pr.append(f"| {c} | {counts(by.values(), c) or '-'} | " + " | ".join(cells) + " |")
    return pr


def table_missing(runs_off, runs_on):
    every = runs_off + runs_on
    pr = ["| Kind of thing | never present in any run | present, never in reach (as shipped) | in reach only in the wide country |", "| --- | --- | --- | --- |"]

    def words(s):
        s = sorted(s)
        return f"{len(s)}: " + ", ".join(s[:40]) + (" ..." if len(s) > 40 else "") if s else "-"
    for c in CATS:
        if c == "news told":
            continue
        dec = set().union(*(set(d["declared"].get(c, {})) for d in every))
        pre = set().union(*(set(d["present"].get(c, {})) for d in every))
        off = set().union(*(set(d["reach"].get(c, {})) for d in runs_off))
        on = set().union(set(), *(set(d["reach"].get(c, {})) for d in runs_on))
        if c == "spells of his own making" and not off:
            pr.append(f"| {c} | - | all {len(pre)} (he can write them, no key casts them) | {words(on - off)} |")
            continue
        pr.append(f"| {c} | {words(dec - pre)} | {words(pre - off)} | {words(on - off)} |")
    return pr


def table_events(by, presets):
    live = list(by[(presets[0], 0)]["look"]["live"])
    pr = ["| | " + " | ".join(presets) + " |", "|" + " --- |" * (len(presets) + 1)]
    for k in live:
        pr.append(f"| {k}, at arrival | " + " | ".join(str(by[(p, 0)]["look"]["live"].get(k, 0)) for p in presets) + " |")
    kinds = collections.Counter()
    for p in presets:
        kinds.update(by[(p, 0)]["present"]["world events"])
    for k, _ in kinds.most_common():
        pr.append(f"| {k}, in 30 days (in his town) | " + " | ".join(
            f"{by[(p, 0)]['present']['world events'].get(k, 0)} ({by[(p, 0)]['reach']['world events'].get(k, 0)})" for p in presets) + " |")
    pr.append("| told to him in 30 days | " + " | ".join(
        ", ".join(f"{k.replace('event.', '')} {n}" for k, n in sorted(by[(p, 0)]["reach"]["news told"].items(), key=lambda x: -x[1])) or "nothing" for p in presets) + " |")
    return pr


def table_quests(by, presets, on):
    pr = ["| | " + " | ".join(presets) + " |", "|" + " --- |" * (len(presets) + 1)]
    for mode in ([0, 1] if on else [0]):
        w = "the wide country" if mode else "as shipped"
        i = {p: by[(p, mode)]["info"] for p in presets}
        pr.append(f"| posted on the board in 30 days, {w} | " + " | ".join(str(i[p]["quests_posted"]) for p in presets) + " |")
        pr.append(f"| of these, posted by the beat engine (m5), {w} | " + " | ".join(str(i[p]["quests_from"].get("m5", 0)) for p in presets) + " |")
        pr.append("| of these, about a town he can go to | " + " | ".join(str(i[p]["quests_reached"]) for p in presets) + " |")
        pr.append("| shown to him about a town he cannot go to | " + " | ".join(str(i[p]["quests_shown_too_far"]) for p in presets) + " |")
    pr.append("| day each great line is offered (he declines each) | " + " | ".join(
        ", ".join(f"{k} {n}" for k, n in sorted(by[(p, 0)]["info"].get("line_days", {}).items(), key=lambda x: x[1])) for p in presets) + " |")
    return pr


def table_apart(groups):
    """groups: [(label, [worlds])]: the mean difference over all pairs, dimension by dimension."""
    rows, heads = collections.OrderedDict(), []
    for label, ws in groups:
        heads.append(label)
        pairs = [apart(a, b) for a, b in itertools.combinations(ws, 2)]
        for part in (0, 1):
            for x in pairs[0][part]:
                rows.setdefault((part, x), []).append(statistics.mean(p[part][x] for p in pairs))
        rows.setdefault((2, "ALL THAT HE LIVES IN AND DOES"), []).append(statistics.mean(statistics.mean(p[0].values()) for p in pairs))
        rows.setdefault((3, "ALL THE NAMES"), []).append(statistics.mean(statistics.mean(p[1].values()) for p in pairs))
    pr = ["| Share that changes between two worlds (mean over pairs) | " + " | ".join(heads) + " |", "|" + " --- |" * (len(heads) + 1)]
    for (part, x), v in rows.items():
        b = "**" if part > 1 else ""
        pr.append(f"| {b}{'name: ' if part == 1 else ''}{x}{b} | " + " | ".join(b + pct(y) + b for y in v) + " |")
    return pr


def pairs_report(label, named):
    """named: [(name, world)]. The verdict of every pair, the same ones by name."""
    same, other = [], []
    for (na, a), (nb, b) in itertools.combinations(named, 2):
        k, n = apart(a, b)
        v = verdict(k, n)
        row = f"{na} and {nb}: {v} (what he lives in and does {pct(statistics.mean(k.values()))} different, names {pct(statistics.mean(n.values()))})"
        (other if v == "different" else same).append(row)
    pr = [f"{label}: {len(same)} of {len(same) + len(other)} pairs are the same world, by content or by all but the names."]
    pr += ["- " + s for s in same]
    if len(other) > 15:
        v = sorted(int(re.search(r"does (\d+)%", s).group(1)) for s in other)
        pr += ["", f"The other {len(other)} pairs differ by {v[0]}% to {v[-1]}% in what he lives in and does (median {v[len(v) // 2]}%)."]
    elif other:
        pr += ["", "Different:"] + ["- " + s for s in other]
    return pr, len(same)


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--presets", default=",".join(PRESETS))
    ap.add_argument("--seeds", default="1-10")
    ap.add_argument("--days", type=int, default=30)
    ap.add_argument("--quick", action="store_true")
    ap.add_argument("--wide", action="store_true")
    ap.add_argument("--jobs", type=int, default=1)
    ap.add_argument("--keep")
    ap.add_argument("--self-test", action="store_true")
    a = ap.parse_args()
    presets = a.presets.split(",")
    lo, _, hi = a.seeds.partition("-")
    seeds = list(range(int(lo), int(hi or lo) + 1))
    if a.self_test:
        return self_test(seeds[0], a.keep)
    on = a.wide
    if a.quick:
        seeds = seeds[:1]
    todo = {(p, seeds[0], m) for m in ([0, 1] if on else [0]) for p in presets} | {(presets[0], s, m) for m in ([0, 1] if on else [0]) for s in seeds}
    if a.jobs > 1:                                 # grown side by side into the folder, read from there below
        a.keep = a.keep or tempfile.mkdtemp(prefix="breadth_keep_")
        with concurrent.futures.ThreadPoolExecutor(a.jobs) as ex:
            list(ex.map(lambda k: world(*k, a.days, keep=a.keep), sorted(todo, key=lambda k: (k[2], k[1], k[0]))))
    by = {(p, m): world(p, seeds[0], m, a.days, keep=a.keep) for m in ([0, 1] if on else [0]) for p in presets}
    sd = {(s, m): by[(presets[0], m)] if s == seeds[0] else world(presets[0], s, m, a.days, keep=a.keep) for m in ([0, 1] if on else [0]) for s in seeds}
    off = [w for (_, m), w in list(by.items()) + list(sd.items()) if not m]
    reg = [w for (_, m), w in list(by.items()) + list(sd.items()) if m]
    print(f"Breadth: {len(presets)} presets at seed {seeds[0]}, {presets[0]} at seeds {seeds[0]}-{seeds[-1]}, {a.days} days each.\n")
    print("## 1. How many kinds\nEach cell: present in the world / in reach as shipped" + (" / in reach in the wide country" if on else "") + ".\n")
    print("\n".join(table_counts(by, presets, on)))
    print("\n## 2. Which kinds are missing (all runs together)\n")
    print("\n".join(table_missing(off, reg)))
    print("\n## 3. World events\n")
    print("\n".join(table_events(by, presets)))
    print("\n## 4. Quests\n")
    print("\n".join(table_quests(by, presets, on)))
    print("\n## 5. How different two worlds are\n")
    groups = []
    for m in ([0, 1] if on else [0]):
        w = "the wide country" if m else "as shipped"
        groups.append((f"six presets, {w}", [by[(p, m)] for p in presets]))
        if len(seeds) > 1:
            groups.append((f"{len(seeds)} seeds, {w}", [sd[(s, m)] for s in seeds]))
    print("\n".join(table_apart([g for g in groups if len(g[1]) > 1])))
    print("\n## 6. The same world under another name\n")
    bad = 0
    for m in ([0, 1] if on else [0]):
        w = "the wide country" if m else "as shipped"
        for label, named in ((f"Presets, {w}", [(p, by[(p, m)]) for p in presets]), (f"Seeds of {presets[0]}, {w}", [(f"seed {s}", sd[(s, m)]) for s in seeds])):
            if len(named) < 2:
                continue
            pr, n = pairs_report(label, named)
            bad += n
            print("\n".join(pr) + "\n")
    faults = [f"{c}: {why} ({w})" for w, ws in (("as shipped", off), ("the wide country", reg)) if ws for c, why in dead(ws)]
    if bad:
        faults.append(f"{bad} pairs of worlds are the same under another name")
    err = sum(w["info"].get("script_errors", 0) for w in off + reg)
    if err:
        faults.append(f"{err} script errors in the logs")
    print("FAULTS:" if faults else "No faults.")
    for f in faults:
        print("- " + f)
    return 1 if faults else 0


def self_test(seed, keep):
    """The clean world, the same one with a kind of thing hidden, and one seed passed off as another."""
    clean = world("old_empire", seed, 0, keep=keep)
    ok = True

    def check(good, what):
        nonlocal ok
        ok = ok and good
        print(f"{'PASS' if good else 'FAIL'} [{what}]")
    base = {c for c, _ in dead([clean])}
    for plant, cat in (("no_dungeons", "dungeon kinds"), ("no_shops", "shops and trades")):
        got = dead([world("old_empire", seed, 0, plant=plant, keep=keep)])
        named = [f"{c}: {why}" for c, why in got if c not in base]
        print(f"planted {plant}: the gauge names {'; '.join(named) or 'nothing'}")
        check(cat not in base and (cat, "NOTHING PRESENT") in got, f"{plant} is named, the whole world is not")
    twin = world("old_empire", seed, 0, plant="twin", keep=keep)          # the same seed grown afresh, called another
    other = world("dark_age", seed, 0, keep=keep)
    pr, n = pairs_report("planted twin", [(f"seed {seed}", clean), ("seed 'other'", twin)])
    print("\n".join(pr))
    check(any("THE SAME WORLD" in x for x in pr), "two seeds that are one are named")
    pr, _ = pairs_report("control", [("old_empire", clean), ("dark_age", other)])
    print("\n".join(pr))
    check(not any("THE SAME WORLD" in x for x in pr), "two worlds with other content are not called one")
    return 0 if ok else 1


if __name__ == "__main__":
    sys.exit(main())
