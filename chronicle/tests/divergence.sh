#!/bin/bash
# Divergence gate (SIM_CONTRACT §16.3, v0.3): a journaled DebugNudgeTrait(+10 Bold) on one notable (the ruler
# of realm #1) at TICK 0 must change the date-free MAJOR-HISTORY sequence by year 100 on >= 10 of 20 seeds,
# and the year-100 state hash must change in EVERY nudged run. Major history = the ordered kinds and actors
# of Founded, Succession, WarDeclared, Peace, SettlementCaptured, Annexed, RealmFell and Revolt (CLI labels
# CROWN, WAR, PEACE, CAPTURE, ANNEX, FALL, MUTINY), dates and event serials stripped. Founded is emitted only
# by worldgen at tick 0, before any nudge, so it is identical in every run of a seed. The +0 control
# (run_m1.sh) must change it on 0 of 20.
# Usage: bash tests/divergence.sh [preset] [years] [nudge]      prints "changed hashchanged" to tests/out/div/result.txt
cd "$(dirname "$0")/.."
CLI=./build/linux/chronicle_cli
P=${1:-../data/config/presets/old_empire.json}
Y=${2:-100}
N=${3:-ruler:bold:+10@0}
OUT=tests/out/div; mkdir -p $OUT
hist() { grep '^\[' "$1" | grep -E '\] #[0-9]+ +(CROWN|WAR|PEACE|CAPTURE|ANNEX|FALL|MUTINY) ' | sed -E 's/^\[[^]]*\] #[0-9]+ +//'; }
finalh() { grep "^year=$Y " "$1" | awk '{print $3}'; }
run() { $CLI --preset $P --seed $1 --years $Y --threads 1 --min-importance 0.3 --hash $2 > $3 2>/dev/null; }
changed=0; hashed=0
# Cached baselines are reused only for the same preset and years, and only if they are newer than the CLI and
# than every file under data/ (presets, config, tables).
KEY="$P $Y"
if [ "$(cat $OUT/base.key 2>/dev/null)" != "$KEY" ] || [ -n "$(find ../data -type f -newer $OUT/base.key 2>/dev/null | head -1)" ]; then
  rm -f $OUT/b*.txt
fi
for s in $(seq 1 20); do
  [ -s $OUT/b$s.txt ] && [ "$(finalh $OUT/b$s.txt)" != "" ] && [ $OUT/b$s.txt -nt $CLI ] || run $s "" $OUT/b$s.txt &
  run $s "--nudge $N" $OUT/n$s.txt &
  if (( s % 4 == 0 )); then wait; fi
done
wait
echo "$KEY" > $OUT/base.key
for s in $(seq 1 20); do
  d=$(diff <(hist $OUT/b$s.txt) <(hist $OUT/n$s.txt) | grep -cE '^[<>]')
  first=$(diff <(hist $OUT/b$s.txt) <(hist $OUT/n$s.txt) | grep -m1 -E '^[<>]' | cut -c1-100)
  hc=no; [ "$(finalh $OUT/b$s.txt)" != "$(finalh $OUT/n$s.txt)" ] && { hc=yes; hashed=$((hashed+1)); }
  printf "seed %2d: history %3d/%3d lines, differing %3d, y%d hash changed %-3s  %s\n" $s $(hist $OUT/b$s.txt | wc -l) $(hist $OUT/n$s.txt | wc -l) $d $Y $hc "$first"
  (( d > 0 )) && changed=$((changed+1))
done
echo "DIVERGENCE ($N): major history changed in $changed/20 seeds; year-$Y hash changed in $hashed/20; target >= 10 and 20/20"
echo "$changed $hashed" > $OUT/result.txt
