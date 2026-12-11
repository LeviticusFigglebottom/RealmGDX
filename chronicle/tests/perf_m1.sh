#!/bin/bash
# Perf (S11), the 400-settlement determinism check and the parallel-coverage gate. M1 target (M0_REPORT S11): 400 settlements x 100 y < 4 s.
# NOT MET in M1 (see docs/M1_TRACK_S.md §2): this script reports the gap and fails only on a regression
# (400 settlements, 6 threads, > 30 s; ~13-17 s measured on 2026-12-10, so a 2x slowdown fails), so a slowdown
# cannot slip through unnoticed.
cd "$(dirname "$0")/.."
CLI=${CLI:-./build/linux/chronicle_cli}; P=../data/config/presets/old_empire.json
# perf.max_settlements lifted so rule R05 does not trim the density of the 400 world (expected 400.06).
BIG="--set world.size=custom --set world.size_km=12.65 --set perf.max_settlements=5000"
rc=0
# Small worlds run serial (S11 round 2 fix pass, kParColdWorld in src/chronicle.cpp): at 40 settlements
# dispatching made 6 threads 3-8 % SLOWER than 1 (spinning workers, ~30 us per sim day). Deterministic gate:
# no pass of the 40 world dispatches at the default par_min (round 2 before the fix: 11,591 of 940,704).
# The timing is reported, best of 3 interleaved, not gated (noise on a shared PC is larger than the effect).
declare -A best; par40=
for i in 1 2 3; do for T in 1 6; do
  out=$($CLI --preset $P --seed 1 --years 100 --quiet --threads $T 2>&1 >/dev/null | grep perf)
  ms=$(echo "$out" | grep -oE 'sim [0-9]+' | grep -oE '[0-9]+')
  (( ${best[$T]:-999999} > ms )) && best[$T]=$ms
  (( T == 6 )) && par40=$(echo "$out" | grep -oE 'parallel [0-9]+' | grep -oE '[0-9]+')
done; done
echo "40 settlements 100y: threads 1 best ${best[1]} ms, threads 6 best ${best[6]} ms (best of 3, interleaved); parallel passes at 6 threads: $par40"
if [ "${par40:-1}" = 0 ]; then echo "   small world serial: OK (0 dispatched passes)"; else echo "   small world serial: FAILED ($par40 dispatched passes)"; rc=1; fi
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
# Parallel coverage (S11 round 2): at the default par_min, hourly notable slots of 8+ go parallel (kParWeight 8),
# so most passes of the 400 world dispatch at 6 threads. Deterministic count: round 1 had 22,085 parallel of
# 206,665 passes in 20 y; round 2 has 187,685. The same run must hash like threads 1 (default partition).
$CLI --preset $P --seed 1 --years 20 --hash --quiet --threads 1 $BIG 2>/dev/null | grep '^year' > /tmp/p1
out=$($CLI --preset $P --seed 1 --years 20 --hash --quiet --threads 6 $BIG 2>&1)
echo "$out" | grep '^year' > /tmp/p6
par=$(echo "$out" | grep -oE 'parallel [0-9]+' | grep -oE '[0-9]+')
echo "400 settlements 20y threads 6 default par-min: $(echo "$out" | grep -oE 'passes [0-9]+ \(parallel [0-9]+\)')"
if [ "${par:-0}" -ge 150000 ]; then echo "   parallel coverage: OK (>= 150000)"; else echo "   parallel coverage: FAILED (< 150000)"; rc=1; fi
if [ "$(wc -l < /tmp/p1)" = 3 ] && cmp -s /tmp/p1 /tmp/p6; then echo "   hashes threads 1 vs 6 (default par-min): IDENTICAL"; else echo "   hashes threads 1 vs 6 (default par-min): MISMATCH"; rc=1; fi
# Over-cap inline relation/fact lists in a save must fail to load (S11 round 2 fix pass).
bash tests/overcap.sh || rc=1
exit $rc
