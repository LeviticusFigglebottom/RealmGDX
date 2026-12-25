#!/bin/bash
# M3 Sites and Buildings gate (SIM_CONTRACT §6.5, §6.9, §17.2 site_descriptor; GAME_PLAN M3 "one hamlet stamped
# from a SiteDescriptor with a building history (founding -> boom -> fire -> rebuild)", exit "two hamlets from
# the same seed with different histories read differently").
#   bash tests/sites.sh          (from WSL hymn; part of run_m1.sh)
# Exit code non-zero on any failure.
cd "$(dirname "$0")/.."
CLI=${CLI:-./build/linux/chronicle_cli}
P=../data/config/presets/old_empire.json
S=../data/config/schema.json
O=tests/out/sites; mkdir -p $O
rc=0
fail() { echo "FAILED: $1"; rc=1; }
# The hamlet of the gate: Old Empire seed 1, settlement #4 (a hamlet from year 0 to 100). The nudge is a debug
# fire journaled at year 20 + 1 tick (the tick the GDExtension's debug_ignite uses after run_years(20)).
H=s4
IGN="--ignite $H@10368001:200:6"
site() { $CLI --preset $P --seed 1 --quiet --site $H --json "$@" 2>/dev/null | tail -1; }

# (a) checks one world line of `--site all`: invariants (incl. lots of different settlements overlapping), the
# per-building ruins equal to the abstract `ruined` counter in every town, and no overlapping lots.
check_world() {   # <label> <world line>
  echo "  $1: $(echo "$2" | sed -E 's/; history.*; ruined/; ruined/')"
  echo "$2" | grep -q 'invariant violations 0$' || fail "$1 invariants"
  echo "$2" | grep -q '(off by 0 in 0 towns)' || fail "$1 ruined dwellings vs settlement.ruined"
  echo "$2" | grep -q 'lot overlaps 0;' || fail "$1 lots of different settlements overlap"
}
echo "== (a) building-table invariants, the ruined mirror and lot overlaps (3 presets x y37/y100 + the verifier's 5 drift worlds)"
for p in old_empire dark_age frontier_colonies; do for y in 37 100; do
  check_world "$p s1 y$y" "$($CLI --preset ../data/config/presets/$p.json --seed 1 --years $y --quiet --site all 2>/dev/null | tail -1)"
done; done
# Worlds where the OP_FIRE_END clamp lowered `ruined` below the standing ruins (verifier 2026-12-11 finding 2:
# 100 vs 63, 114 vs 107, 2073 vs 1238, 507 vs 147, 376 vs 358 before buildings_cleared).
for c in "old_empire 3 100" "old_empire 77 63" "daggerfall_classic 2 100" "daggerfall_classic 77 100" "daggerfall_classic 3 63"; do
  set -- $c
  check_world "$1 s$2 y$3" "$($CLI --preset ../data/config/presets/$1.json --seed $2 --years $3 --quiet --site all 2>/dev/null | tail -1)"
done
# The 400-settlement world (perf_m1.sh's): 17,419 overlapping lots and 2,774 vs 2,612 ruins before the fix.
check_world "400-world s1 y100 (threads 6)" "$($CLI --preset $P --seed 1 --years 100 --quiet --threads 6 --site all   --set world.size=custom --set world.size_km=12.65 --set perf.max_settlements=5000 2>/dev/null | tail -1)"

echo "== (b) same seed + same history: byte-identical SiteDescriptor (threads 1 vs 6 par-min 1, twice, save/load)"
site --years 40 --threads 1 $IGN > $O/ign_t1.json
site --years 40 --threads 6 --par-min 1 $IGN > $O/ign_t6.json
site --years 40 --threads 6 $IGN > $O/ign_t6b.json
$CLI --preset $P --seed 1 --years 30 --quiet $IGN --save-at 30:$O/ign_y30.sav >/dev/null 2>&1
$CLI --load $O/ign_y30.sav --schema $S --years 40 --quiet --site $H --json 2>/dev/null | tail -1 > $O/ign_load.json
site --years 40 > $O/ctl_a.json
site --years 40 --threads 1 > $O/ctl_b.json
for f in ign_t6 ign_t6b ign_load; do
  if [ -s $O/ign_t1.json ] && cmp -s $O/ign_t1.json $O/$f.json; then echo "  $f: IDENTICAL ($(wc -c < $O/$f.json) bytes)"; else fail "$f differs from ign_t1"; fi
done
cmp -s $O/ctl_a.json $O/ctl_b.json && echo "  control twice: IDENTICAL ($(wc -c < $O/ctl_a.json) bytes)" || fail "control run not reproducible"

echo "== (c) different histories (fire nudge at y20 vs none): the building histories differ"
python3 - $O/ctl_a.json $O/ign_t1.json <<'PY' || rc=1
import json, sys
a, b = (json.load(open(f)) for f in sys.argv[1:3])
def hist(d): return {x["slot"]: [(h["tick"], h["change"]) for h in x["history"]] for x in d["buildings"]}
def changes(d): return sorted(set(h["change"] for x in d["buildings"] for h in x["history"]))
ha, hb = hist(a), hist(b)
diff = sum(1 for k in set(ha) | set(hb) if ha.get(k) != hb.get(k))
burn = lambda d: sum(1 for x in d["buildings"] for h in x["history"] if h["change"] in ("burned", "demolished"))
reb = lambda d: sum(1 for x in d["buildings"] for h in x["history"] if h["change"] == "rebuilt")
fires = lambda d: [h["kind_token"] for h in d["history"]]
print(f"  {a['name']} (#{a['settlement'] & ((1<<55)-1)}, {a['settlement_kind']}, {a['biome']}) at y{a['year']}:")
print(f"    no nudge : {len(a['buildings'])} buildings, burned/demolished {burn(a)}, rebuilt {reb(a)}, changes {changes(a)}, site history {fires(a)}")
print(f"    fire y20 : {len(b['buildings'])} buildings, burned/demolished {burn(b)}, rebuilt {reb(b)}, changes {changes(b)}, site history {fires(b)}")
print(f"    buildings whose history differs: {diff} of {len(set(ha) | set(hb))}")
ok = diff > 0 and burn(b) > 0 and reb(b) > 0 and burn(a) == 0
# the chapters in order: the place has founded and built (growth) houses, and some house burned then was rebuilt
def chapter(h):
    cs = [c for _, c in h]
    return "burned" in cs and "rebuilt" in cs[cs.index("burned"):]
allc = changes(b)
seq_ok = "founded" in allc and "built" in allc and any(chapter(h) for h in hb.values())
print(f"    founded + built (growth) + a house burned then rebuilt: {seq_ok}")
sys.exit(0 if ok and seq_ok else 1)
PY
[ $? = 0 ] || fail "histories do not differ as expected"

echo "== (d) descriptor checks: tokens vs data/structures, lots inside the footprint, one plot per lot, roads, no lot overlap across settlements"
$CLI --preset $P --seed 1 --years 100 --quiet --site all --site-out $O/all_y100.jsonl >/dev/null 2>&1
python3 - $O/all_y100.jsonl ../data/structures/types <<'PY' || rc=1
import json, sys, glob, os
types = {}
for f in glob.glob(os.path.join(sys.argv[2], "*.json")):
    for t in json.load(open(f))["types"]: types[t["id"]] = t
bad = 0; seen = {}; nb = 0; nroads = 0
for line in open(sys.argv[1]):
    d = json.loads(line)
    fp = d["footprint"]; cells = set()
    nroads += len(d["roads"])
    for b in d["buildings"]:
        nb += 1
        t = types.get(b["type"])
        if not t or t["role"] != b["role"] or t["rollout"] != "M3": bad += 1; print("  token mismatch", b["type"], b["role"])
        seen[b["type"]] = seen.get(b["type"], 0) + 1
        l = b["lot"]
        if not (fp[0] <= l[0] < l[2] <= fp[2] and fp[1] <= l[1] < l[3] <= fp[3]): bad += 1
        c = ((l[0] + l[2]) // 2, (l[1] + l[3]) // 2)
        if c in cells: bad += 1
        cells.add(c)
        if not b["history"] or b["history"][0]["change"] not in ("founded", "built"): bad += 1
        if any(b["history"][i]["tick"] > b["history"][i + 1]["tick"] for i in range(len(b["history"]) - 1)): bad += 1
    if [b["slot"] for b in d["buildings"]] != list(range(len(d["buildings"]))): bad += 1
# Lots of DIFFERENT settlements must not overlap (the footprint test above cannot see this: the footprint is the
# union of the settlement's own lots). Sweep on x0, independent of the C++ check.
lots = sorted((b["lot"], i) for i, line in enumerate(open(sys.argv[1])) for b in json.loads(line)["buildings"])
cross = 0
for a in range(len(lots)):
    la, sa = lots[a]
    for b in range(a + 1, len(lots)):
        lb, sb = lots[b]
        if lb[0] >= la[2]: break
        if sa != sb and lb[1] < la[3] and la[1] < lb[3]: cross += 1
print(f"  {nb} buildings in 40 settlements, types {dict(sorted(seen.items()))}, {nroads} roads, violations {bad}, lots overlapping another settlement's {cross}")
sys.exit(0 if bad == 0 and cross == 0 and len(seen) == 5 else 1)
PY
[ $? = 0 ] || fail "descriptor checks"

echo "== (e) pre-M3 save (contract 0.3 without BLDG/SITE, tests/saves/pre_m3_dark_age_y10.sav.gz) loads and migrates"
gzip -dc tests/saves/pre_m3_dark_age_y10.sav.gz > $O/pre_m3.sav
# Right at the load (--years 10 = the save's year, zero ticks run): the migration alone must give every household
# its house and put the save's 28 ruins into houses (before the fix: 40 buildings, 1,837 violations, 0 vs 28).
check_world "load y10, zero ticks" "$($CLI --load $O/pre_m3.sav --schema $S --years 10 --quiet --site all 2>/dev/null | tail -1)"
l=$($CLI --load $O/pre_m3.sav --schema $S --years 10 --quiet --site all 2>/dev/null | tail -1)
echo "$l" | grep -q 'settlement.ruined 0 ' && fail "the fixture should carry ruins at y10"
check_world "load y10 -> y20" "$($CLI --load $O/pre_m3.sav --schema $S --years 20 --quiet --site all 2>/dev/null | tail -1)"

echo "== (f) a debug fire at a settlement id that does not exist is ignored (no crash, same world as no fire)"
# The journal entry itself is saved (SCHD holds the journal, and H covers SCHD), so compare every OTHER chunk.
w10() { $CLI --preset $P --seed 1 --years 10 --hash --quiet "$@" 2>/dev/null | grep '^year=10 ' | sed -E 's/ H=0x[0-9a-f]+//; s/ SCHD=[0-9a-f]+//'; }
ref=$(w10)
n=$($CLI --preset $P --seed 1 --years 0 --quiet 2>/dev/null | grep -oE 'settlements=[0-9]+' | cut -d= -f2)
for t in s9999 s$((n + 1)) s0 0x0100000000000001; do
  got=$(w10 --ignite $t@y1:200:2)
  if [ -n "$ref" ] && [ "$got" = "$ref" ]; then echo "  --ignite $t@y1 ($n settlements): ignored, year-10 world chunks identical"; else fail "--ignite $t"; fi
done
got=$(w10 --ignite s4@y1:200:2)
[ -n "$got" ] && [ "$got" != "$ref" ] && echo "  control --ignite s4@y1: year-10 world chunks differ (the check can see a fire)" || fail "control fire had no effect"

[ $rc = 0 ] && echo "SITES: ALL PASS" || echo "SITES: FAILURES"
exit $rc
