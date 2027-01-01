#!/bin/bash
# M1 Track S test suite (Linux half). Run from WSL hymn:  bash chronicle/tests/run_m1.sh
# The Windows half (MinGW .exe and the MinGW DLL through Godot) is tests/run_tests.ps1.
# Exit code is non-zero if ANY gate fails (determinism, save/load, journal replay, goldens, rules,
# divergence >= 10/20 with a 0/20 control, perf regression guard).
cd "$(dirname "$0")/.."
OUT=tests/out; mkdir -p $OUT
CLI=./build/linux/chronicle_cli
P=../data/config/presets/old_empire.json
S=../data/config/schema.json
yr() { grep '^year=' "$1"; }
rc=0
fail() { echo "FAILED: $1"; rc=1; }

echo "== build + lint + c++17 + mingw"
JOBS=${JOBS:-4}
{ make -j"$JOBS" >/dev/null && make -j"$JOBS" mingw >/dev/null && bash tests/lint.sh && make -s cxx17; } || fail build

echo "== (0) S14 knob ids + rule evaluator (C++ vs Python twin)"
bash tests/rules.sh || fail rules
bash tests/streams_bind.sh || fail "stream bindings (13.3)"

echo "== (1) determinism: threads 1 vs 6 (forced parallel, --par-min 1), Old Empire seed 1, 100 y"
$CLI --preset $P --seed 1 --years 100 --hash --quiet --threads 1             > $OUT/m1_t1.txt 2>/dev/null
$CLI --preset $P --seed 1 --years 100 --hash --quiet --threads 6 --par-min 1 > $OUT/m1_t6.txt 2>/dev/null
if [ "$(yr $OUT/m1_t1.txt | wc -l)" = 11 ] && cmp -s <(yr $OUT/m1_t1.txt) <(yr $OUT/m1_t6.txt); then
  echo "threads 1 vs 6: IDENTICAL ($(yr $OUT/m1_t1.txt | wc -l) decade hashes, 16 chunk hashes each)"; else fail "threads 1 vs 6"; fi
yr $OUT/m1_t1.txt | cut -c1-50 | sed -n '1p;6p;11p'

echo "== (2) save/load round-trip"
$CLI --preset $P --seed 1 --years 40 --quiet --save-at 30:$OUT/m1_y30.sav 2>/dev/null | grep saved
$CLI --load $OUT/m1_y30.sav --schema $S --years 100 --hash --quiet 2>/dev/null > $OUT/m1_load.txt
if [ "$(yr $OUT/m1_load.txt | wc -l)" = 7 ] && cmp -s <(yr $OUT/m1_t1.txt | grep -vE '^year=(0|10|20|30) ') <(yr $OUT/m1_load.txt); then
  echo "save@y30 -> load -> y100: IDENTICAL to the straight run (7 decade hashes)"; else fail "save/load"; fi
# Journal replay (contract §16.3): keyframe y30 saved WITHOUT the nudge; snapshot y37 from a run whose
# journal holds a nudge arriving at y32. --verify-replay must re-apply that entry to reach the snapshot.
$CLI --preset $P --seed 1 --years 38 --quiet --save-at 37:$OUT/m1_y37n.sav --nudge ruler:bold:+10@y32 2>/dev/null | grep saved
$CLI --verify-replay $OUT/m1_y30.sav $OUT/m1_y37n.sav --schema $S | tee $OUT/m1_vr.txt
grep -q '1 replayed in between.*MATCH' $OUT/m1_vr.txt || fail "verify-replay with a journal entry"
$CLI --preset $P --seed 1 --years 38 --quiet --save-at 37:$OUT/m1_y37.sav 2>/dev/null >/dev/null
$CLI --verify-replay $OUT/m1_y30.sav $OUT/m1_y37.sav --schema $S > $OUT/m1_vr0.txt
if cmp -s <(grep -o 'snapshot H=[0-9a-fx]*' $OUT/m1_vr.txt) <(grep -o 'snapshot H=[0-9a-fx]*' $OUT/m1_vr0.txt); then fail "journal entry had no effect"
else echo "  (control: the y37 snapshot without the nudge has a different hash, so the replayed entry mattered)"; fi
# A truly PENDING journal entry: the nudge arrives at y2, the save is at y1, so the entry is in the saved
# journal but not yet applied. Load -> y30 must equal the straight run with the nudge, and differ from no nudge.
$CLI --preset $P --seed 1 --years 2 --quiet --save-at 1:$OUT/m1_n1.sav --nudge ruler:bold:+10@y2 2>/dev/null | grep saved
$CLI --load $OUT/m1_n1.sav --schema $S --years 30 --hash --quiet 2>/dev/null | grep '^year=' | tail -1 > $OUT/m1_n_load.txt
$CLI --preset $P --seed 1 --years 30 --hash --quiet --nudge ruler:bold:+10@y2 2>/dev/null | grep '^year=' | tail -1 > $OUT/m1_n_straight.txt
$CLI --preset $P --seed 1 --years 30 --hash --quiet 2>/dev/null | grep '^year=' | tail -1 > $OUT/m1_n_none.txt
if cmp -s $OUT/m1_n_load.txt $OUT/m1_n_straight.txt && ! cmp -s $OUT/m1_n_load.txt $OUT/m1_n_none.txt; then
  echo "save@y1 with a pending nudge (arrives y2) -> load -> y30: IDENTICAL to the straight nudged run, differs from no nudge"
  echo "  $(cut -c1-48 $OUT/m1_n_load.txt) (no nudge: $(grep -o 'H=0x[0-9a-f]*' $OUT/m1_n_none.txt | head -1))"
else fail "pending journal round-trip"; fi

echo "== (3) goldens (6 presets x seed 1 x 50 y) and goldens-long (6 presets x seeds 1-3 x 100 y)"
bash tests/goldens.sh || fail goldens
bash tests/goldens_long.sh || fail goldens-long

echo "== (4) divergence (§16.3 v0.3): ruler of realm #1 +10 Bold at tick 0, 20 seeds"
bash tests/divergence.sh | tail -21
read changed hashed < tests/out/div/result.txt
(( changed >= 10 )) || fail "divergence $changed/20 < 10"
(( hashed == 20 )) || fail "nudged year-100 hash unchanged in $((20 - hashed)) run(s)"
echo "-- control (+0 Bold: same journal entry and NUDGE event, no trait change)"
bash tests/divergence.sh $P 100 ruler:bold:+0@0 | tail -1
read cchanged chashed < tests/out/div/result.txt
(( cchanged == 0 )) || fail "control changed $cchanged/20"

echo "== (4b) two players (§20.7): 2 slots, scripted commands + deed, arrival-order swap, threads, save/reload, replay, delta round trip"
bash tests/two_players.sh > $OUT/m1_players.txt; prc=$?
tail -9 $OUT/m1_players.txt
(( prc == 0 )) || fail "two players"
echo "-- delta round trip on a big world (Old Empire seed 1, base y30 -> y100)"
$CLI --preset $P --seed 1 --years 100 --quiet --threads 6 --delta-check 30 2>/dev/null | grep '^delta-check' | tee $OUT/m1_delta.txt
grep -q 'BYTE-IDENTICAL.*ok$' $OUT/m1_delta.txt || fail "delta round trip"

echo "== (4c) M3 sites and buildings (tests/sites.sh): invariants, byte-identical descriptors, history divergence, tokens, pre-M3 save"
bash tests/sites.sh > $OUT/m1_sites.txt; src=$?
cat $OUT/m1_sites.txt
(( src == 0 )) || fail "sites"

echo "== (4d) M4 Living Valley (tests/m4_valley.sh): ANML v1, local prices, caravans, Deeds, 6 Situations, clocks, organic moot, negative controls"
bash tests/m4_valley.sh > $OUT/m1_m4_valley.txt; m4rc=$?
cat $OUT/m1_m4_valley.txt
(( m4rc == 0 )) || fail "m4_valley"

echo "== (4e) player directives (tests/directives.sh): validation, effects vs a twin, lapse, save/load + delta, hash neutrality"
bash tests/directives.sh > $OUT/m1_directives.txt; drc=$?
cat $OUT/m1_directives.txt
(( drc == 0 )) || fail "directives"

echo "== (4f) tax at the collector (tests/tax.sh): OP_P_TAX treasury in coin, refusal's unrest and standing, rejections, save/load + delta"
bash tests/tax.sh > $OUT/m1_tax.txt; trc=$?
cat $OUT/m1_tax.txt
(( trc == 0 )) || fail "tax"

echo "== (4g) live caravan hazards (tests/caravan_delay.sh): no player = no change, delays and road raids with a player, threads, save/load + delta"
bash tests/caravan_delay.sh > $OUT/m1_caravan_delay.txt; cdrc=$?
cat $OUT/m1_caravan_delay.txt
(( cdrc == 0 )) || fail "caravan_delay"

echo "== (4h) plots against a ruler (tests/plots.sh): standing gates, coup, crushed, betrayed, a nobody's head, rising, save/load + delta, claimant probe threads 1 = 4"
bash tests/plots.sh > $OUT/m1_plots.txt; plrc=$?
cat $OUT/m1_plots.txt
(( plrc == 0 )) || fail "plots"

echo "== (4h2) succession by claim (tests/claim.sh): OP_P_SEAT validation, the named claimant crowned, killed-then-crowned, save/load + delta"
bash tests/claim.sh > $OUT/m1_claim.txt; crrc=$?
cat $OUT/m1_claim.txt
(( crrc == 0 )) || fail "claim"

echo "== (4h3) the common man at his ruler's court (tests/bear.sh): a tribute asked, his answer carried four ways, the war that names the bearer, planted"
bash tests/bear.sh > $OUT/m1_bear.txt; berc=$?
cat $OUT/m1_bear.txt
(( berc == 0 )) || fail "bear"
BEAR_PLANT=1 ./build/linux/bear_test > /dev/null && fail "bear: the planted fault was not caught"

echo "== (4i) roads up for a small realm (tests/rise.sh): politics.model=living leagues, momentum, claims and unions, able rulers, hired swords, why() chains"
bash tests/rise.sh > $OUT/m1_rise.txt; rirc=$?
cat $OUT/m1_rise.txt
(( rirc == 0 )) || fail "rise"

echo "== (4k) lairs (tests/lairs.sh): dens grow, breed out, raid a town, are hunted and cleared; the guard against a standstill"
bash tests/lairs.sh > $OUT/m1_lairs.txt; larc=$?
cat $OUT/m1_lairs.txt
(( larc == 0 )) || fail "lairs"

echo "== (4j) world sites (tests/world_sites.sh): read-only POI/dungeon view, no wet sites, a dungeon in every v2 world, planted faults"
bash tests/world_sites.sh > $OUT/m1_world_sites.txt; wsrc=$?
tail -6 $OUT/m1_world_sites.txt
(( wsrc == 0 )) || fail "world_sites"

echo "== (4k) same seed and same deeds, same history (tests/same_history.sh): living politics and economy, 6 presets x 2 seeds, threads 1 = 8, a save in mid-war and mid-plot, a planted fault"
bash tests/same_history.sh > $OUT/m1_same_history.txt; shrc=$?
tail -14 $OUT/m1_same_history.txt
(( shrc == 0 )) || fail "same_history"
bash tests/same_history.sh --plant > /dev/null && fail "same_history does not catch its planted fault"

echo "== (4o) the history keeps to the world's own rule (tests/own_rule.py): politics.max_realm_share on the first morning; a planted fault"
python3 tests/own_rule.py > $OUT/m1_own_rule.txt; orrc=$?
cat $OUT/m1_own_rule.txt
(( orrc == 0 )) || fail "own_rule"
python3 tests/own_rule.py --seeds 1-4 --plant > /dev/null && fail "own_rule does not catch its planted fault"
echo "== (4p) a ruler feeds a town whose granary burnt (tests/relief.sh): fair bread again in weeks, no grain made; a planted fault"
bash tests/relief.sh > $OUT/m1_relief.txt; rlrc=$?
cat $OUT/m1_relief.txt
(( rlrc == 0 )) || fail "relief"
bash tests/relief.sh --plant > /dev/null && fail "relief does not catch its planted fault"
echo "== (4p2) the crown's works (tests/works.sh): what the month's wages pay for has a name and a cause; a planted fault"
bash tests/works.sh > $OUT/m1_works.txt; wkrc=$?
cat $OUT/m1_works.txt
(( wkrc == 0 )) || fail "works"
bash tests/works.sh --plant > /dev/null && fail "works does not catch its planted fault"
echo "== (4p3) a hungry town whose ruler sent nothing rises (tests/riot.sh): its ground, its end, how often; two planted faults"
bash tests/riot.sh > $OUT/m1_riot.txt; rtrc=$?
cat $OUT/m1_riot.txt
(( rtrc == 0 )) || fail "riot"
for k in 1 2; do bash tests/riot.sh --plant $k > /dev/null && fail "riot does not catch its planted fault $k"; done
echo "== (4p4) a player at the risen town (tests/riot_play.sh): bread, a word to the ruler, a side; a planted fault"
bash tests/riot_play.sh > $OUT/m1_riot_play.txt; rprc=$?
cat $OUT/m1_riot_play.txt
(( rprc == 0 )) || fail "riot_play"
bash tests/riot_play.sh --plant > /dev/null && fail "riot_play does not catch its planted fault"
echo "== (4p5) a ruler who sees to a town himself (tests/own_works.sh); a planted fault"
bash tests/own_works.sh > $OUT/m1_own_works.txt; owrc=$?
cat $OUT/m1_own_works.txt
(( owrc == 0 )) || fail "own_works"
bash tests/own_works.sh --plant > /dev/null && fail "own_works does not catch its planted fault"
echo "== (4p6) whoever spoke for a risen town before the bench (tests/trial.sh); a planted fault"
bash tests/trial.sh > $OUT/m1_trial.txt; trrc=$?
cat $OUT/m1_trial.txt
(( trrc == 0 )) || fail "trial"
bash tests/trial.sh --plant > /dev/null && fail "trial does not catch its planted fault"
echo "== (4q) a lord of one vast realm plots for a wrong of his own (tests/plot_causes.sh): one world in five to six, elsewhere as it was; a planted fault"
bash tests/plot_causes.sh > $OUT/m1_plot_causes.txt; pwrc=$?
cat $OUT/m1_plot_causes.txt
(( pwrc == 0 )) || fail "plot_causes"
bash tests/plot_causes.sh --plant > /dev/null && fail "plot_causes does not catch its planted fault"
echo "== (4r) a player's town, its year day by day (tests/town_year.sh): nobody twice, nobody left out, without a player bit for bit; two planted faults"
bash tests/town_year.sh > $OUT/m1_town_year.txt; tyrc=$?
cat $OUT/m1_town_year.txt
(( tyrc == 0 )) || fail "town_year"
echo "== (4s) the seat of a council or a free city is voted on once a year (tests/elections.sh): only while a player is joined; a planted fault"
bash tests/elections.sh > $OUT/m1_elections.txt; elrc=$?
cat $OUT/m1_elections.txt
(( elrc == 0 )) || fail "elections"
bash tests/elections.sh --plant > /dev/null && fail "elections does not catch its planted fault"
echo "== (4l) older saves keep every name (tests/old_names.sh); a new living world has names of its own; a planted fault"
bash tests/old_names.sh > $OUT/m1_old_names.txt; onrc=$?
cat $OUT/m1_old_names.txt
(( onrc == 0 )) || fail "old_names"
bash tests/old_names.sh --plant > /dev/null && fail "old_names does not catch its planted fault"
echo "== (4m) a player's place (tests/places.sh): founding, one household at a time with a true reason, leaving, levy, raid, help, save/load + delta, 22 planted faults"
bash tests/places.sh > $OUT/m1_places.txt; plcrc=$?
tail -12 $OUT/m1_places.txt
(( plcrc == 0 )) || fail "places"

echo "== (4n) a player's place over the centuries (tests/places_centuries.sh): lived in and no machine, one owner of its safety, empty houses no prize, heirs, deaths, fallen realms, threads, save/load + delta, 22 planted faults"
bash tests/places_centuries.sh > $OUT/m1_places_centuries.txt; pcrc=$?
cat $OUT/m1_places_centuries.txt
(( pcrc == 0 )) || fail "places_centuries"

echo "== (5) fire outcomes at default settings (3 presets x 3 seeds x 100 y)"
bash tests/fire_stats.sh 100

echo "== (6) perf"
bash tests/perf_m1.sh || fail "perf regression guard"
[ $rc = 0 ] && echo "RUN_M1: ALL GATES PASS" || echo "RUN_M1: FAILURES (see FAILED lines)"
exit $rc
