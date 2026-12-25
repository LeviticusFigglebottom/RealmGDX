#!/bin/bash
# 2-player headless gate (MULTIPLAYER_READY, SIM_CONTRACT §20): two slots join, focus on different
# provinces, issue commands and a deed through the journal -> P0 two-phase queue. Checks:
#   1. players exist, invalid inputs are rejected (dup seq, gap, forged actor), compression = min.
#   2. arrival-order invariance: same-tick inputs submitted in reverse order -> identical hash.
#   3. threads 1 == threads 6.
#   4. save at year 3, reload, continue to year 10 -> identical hash; --verify-replay keyframe -> snapshot.
#   5. delta round trip (year 3 base -> year 10) is byte-identical.
#   6. players change the world (hash differs from the no-player run).
set -u
cd "$(dirname "$0")/.."
CLI=./build/linux/chronicle_cli
P=../data/config/presets/old_empire.json
S=tests/players/two_players.txt
T=$(mktemp -d)
fail=0
run() { $CLI --preset $P --seed 7 --years 10 --hash --quiet "$@" 2>&1; }
last() { grep '^year=10 ' | awk '{print $3}'; }
run --threads 1 --players $S > $T/a.txt
cat $T/a.txt | grep -E '^players|^  slot|^  rejected'
HA=$(last < $T/a.txt)
grep -q '^players: 2 slot(s), 3 rejected' $T/a.txt || { echo "FAIL: expected 2 slots and 3 rejected inputs"; fail=1; }
grep -q 'slot 0 .* active' $T/a.txt && grep -q 'slot 1 .* active' $T/a.txt || { echo "FAIL: both slots should be active at the end"; fail=1; }
HB=$(run --threads 1 --players $S --players-reverse | last)
[ "$HA" = "$HB" ] && echo "PASS arrival-order invariance $HA" || { echo "FAIL arrival order: $HA vs $HB"; fail=1; }
HC=$(run --threads 6 --players $S | last)
[ "$HA" = "$HC" ] && echo "PASS threads 1 == 6" || { echo "FAIL threads: $HA vs $HC"; fail=1; }
run --threads 6 --players $S --save-at 3:$T/k3.sav --save-at 10:$T/s10.sav > /dev/null
HD=$($CLI --load $T/k3.sav --years 10 --hash --quiet --threads 6 --players $S --schema ../data/config/schema.json 2>&1 | last)
[ "$HA" = "$HD" ] && echo "PASS save y3 -> reload -> y10" || { echo "FAIL reload: $HA vs $HD"; fail=1; }
$CLI --verify-replay $T/k3.sav $T/s10.sav --schema ../data/config/schema.json | grep -q MATCH && echo "PASS verify-replay with player journal" || { echo "FAIL verify-replay"; fail=1; }
DL=$(run --threads 6 --players $S --delta-check 3 | grep '^delta-check')
echo "$DL"
echo "$DL" | grep -q 'BYTE-IDENTICAL.*ok$' || { echo "FAIL delta round trip"; fail=1; }
H0=$(run --threads 6 | last)
[ "$H0" != "$HA" ] && echo "PASS players change the world" || { echo "FAIL players had no effect"; fail=1; }
rm -rf $T
[ $fail = 0 ] && echo "two_players: PASS" || echo "two_players: FAIL"
exit $fail
