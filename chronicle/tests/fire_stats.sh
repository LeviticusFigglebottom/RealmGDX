#!/bin/bash
# Fire outcome distribution at default settings (verifier finding 4): fires, fought, max/median burned,
# great fires (>= 50 % burned, BUILDING_BURNED). Usage: bash tests/fire_stats.sh [years] [extra args...]
cd "$(dirname "$0")/.."
CLI=./build/linux/chronicle_cli; Y=${1:-100}; shift
OUT=tests/out/fire; mkdir -p $OUT
for p in old_empire daggerfall_classic shattered_provinces; do for s in 1 2 3; do
  $CLI --preset ../data/config/presets/$p.json --seed $s --years $Y --threads 1 --min-importance 0 "$@" > $OUT/${p}_$s.txt 2>/dev/null &
done; done; wait
cat $OUT/*.txt | grep -oE 'FIRE OUT .* ([0-9]+)% burned' | grep -oE '[0-9]+% burned' | tr -d '% burned' | sort -n > $OUT/burned.txt
n=$(wc -l < $OUT/burned.txt); great=$(awk '$1>=50' $OUT/burned.txt | wc -l); big=$(awk '$1>=25' $OUT/burned.txt | wc -l)
med=$(awk -v n=$n 'NR==int((n+1)/2)' $OUT/burned.txt); max=$(tail -1 $OUT/burned.txt)
sack=$(cat $OUT/*.txt | grep -c ' SACK ')
echo "FIRES: $n fires over 3 presets x 3 seeds x $Y y: median ${med}% burned, max ${max}%, >=25%: $big, great (>=50%): $great, sacks: $sack"
