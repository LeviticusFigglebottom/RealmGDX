#!/bin/bash
# Perf (S11) and the 400-settlement determinism check. M1 target (M0_REPORT S11): 400 settlements x 100 y < 4 s.
# NOT MET in M1 (see docs/M1_TRACK_S.md §2): this script reports the gap and fails only on a regression
# (400 settlements, 6 threads, > 30 s; ~13-17 s measured on 2026-12-10, so a 2x slowdown fails), so a slowdown
# cannot slip through unnoticed.
cd "$(dirname "$0")/.."
CLI=./build/linux/chronicle_cli; P=../data/config/presets/old_empire.json
# perf.max_settlements lifted so rule R05 does not trim the density of the 400 world (expected 400.06).
BIG="--set world.size=custom --set world.size_km=12.65 --set perf.max_settlements=5000"
for T in 1 6; do echo -n "40 settlements 100y threads $T: "; $CLI --preset $P --seed 1 --years 100 --quiet --threads $T 2>&1 >/dev/null | grep perf; done
rc=0
for T in 1 6; do
  out=$($CLI --preset $P --seed 1 --years 100 --quiet --summary --threads $T $BIG 2>&1)
  ms=$(echo "$out" | grep -oE 'sim [0-9.]+ ms' | grep -oE '[0-9.]+')
  echo "400 settlements 100y threads $T: $(echo "$out" | grep perf)"
  echo "   year 100: $(echo "$out" | grep -oE '^population [0-9]+, notables [0-9]+ \(promoted [0-9]+\)'), realms $(echo "$out" | grep -c '^  the '), $(echo "$out" | grep -oE 'famines [0-9]+'), $(echo "$out" | grep -oE 'caravans lost [0-9]+')"
  s=${ms%.*}; echo "   S11 target 4000 ms: $( (( s < 4000 )) && echo MET || echo "MISSED by $((s / 4000)).$(( (s % 4000) * 10 / 4000 ))x")"
  (( T == 6 && s > 30000 )) && { echo "   PERF REGRESSION: > 30 s"; rc=1; }
done
$CLI --preset $P --seed 1 --years 100 --hash --quiet --threads 1 $BIG 2>/dev/null | grep '^year' > /tmp/b1; $CLI --preset $P --seed 1 --years 100 --hash --quiet --threads 6 --par-min 1 $BIG 2>/dev/null | grep '^year' > /tmp/b6
if [ "$(wc -l < /tmp/b1)" = 11 ] && cmp -s /tmp/b1 /tmp/b6; then echo "400-settlement hashes threads 1 vs 6 (par-min 1): IDENTICAL (11 decades)"; else echo "400-settlement: MISMATCH"; rc=1; fi
exit $rc
