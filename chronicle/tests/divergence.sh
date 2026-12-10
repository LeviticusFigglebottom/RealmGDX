#!/bin/bash
# Causality test (M1 Track S): a single-notable nudge (the ruler of realm #1, +10 Bold at year 1)
# must change MAJOR HISTORY in >= 10 of 20 seeds. Major history = the ordered sequence of
# WAR/PEACE/MUTINY/RECOGNISE/FALL/ANNEX/CAPTURE/CROWN/PACT/SACK lines over 100 years, with dates
# and event serials stripped (a war that merely shifts by a month does not count; a different war,
# winner, ruler or capture does). Also reports the looser M0 measure (any dated major line).
# Usage: bash tests/divergence.sh [preset] [years] [nudge]
cd "$(dirname "$0")/.."
CLI=./build/linux/chronicle_cli
P=${1:-../data/config/presets/old_empire.json}
Y=${2:-100}
N=${3:-ruler:bold:+10@y1}
OUT=tests/out/div; mkdir -p $OUT
hist() { grep '^\[' "$1" | grep -E '\] #[0-9]+ +(WAR|PEACE|MUTINY|RECOGNISE|FALL|ANNEX|CAPTURE|CROWN|PACT|SACK|CHARTER|FEALTY) ' | sed -E 's/^\[[^]]*\] #[0-9]+ +//'; }
loose() { grep '^\[' "$1" | grep -v NUDGE | sed -E 's/#[0-9]+ +//'; }
run() { $CLI --preset $P --seed $1 --years $Y --threads 1 --min-importance 0.3 --summary $2 > $3 2>/dev/null; }
# Border proxy (contract §16.3 "moves at least one border"): the final realm lineup, i.e. each living realm
# with its settlement count, from --summary.
lineup() { grep -E '^  the ' "$1" | sed -E 's/  +pop.*//; s/ +/ /g'; }
changed=0; lchanged=0; borders=0
for s in $(seq 1 20); do
  run $s "" $OUT/b$s.txt &
  run $s "--nudge $N" $OUT/n$s.txt &
  if (( s % 4 == 0 )); then wait; fi
done
wait
for s in $(seq 1 20); do
  d=$(diff <(hist $OUT/b$s.txt) <(hist $OUT/n$s.txt) | grep -cE '^[<>]')
  l=$(diff <(loose $OUT/b$s.txt) <(loose $OUT/n$s.txt) | grep -cE '^[<>]')
  first=$(diff <(hist $OUT/b$s.txt) <(hist $OUT/n$s.txt) | grep -m1 -E '^[<>]' | cut -c1-110)
  printf "seed %2d: history lines %3d/%3d, differing %3d (loose %4d)  %s\n" $s $(hist $OUT/b$s.txt | wc -l) $(hist $OUT/n$s.txt | wc -l) $d $l "$first"
  (( d > 0 )) && changed=$((changed+1)); (( l > 0 )) && lchanged=$((lchanged+1))
  cmp -s <(lineup $OUT/b$s.txt) <(lineup $OUT/n$s.txt) || borders=$((borders+1))
done
echo "DIVERGENCE: major history changed in $changed/20 seeds (loose M0 measure: $lchanged/20; final realm lineup/borders differ: $borders/20); target >= 10"
echo "$changed $borders" > $OUT/result.txt
