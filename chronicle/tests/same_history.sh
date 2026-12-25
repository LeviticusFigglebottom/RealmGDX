#!/bin/bash
# Same seed and same deeds give the same history, also across a save (VISION 4.2; cloud PR, centuries). For all six
# presets as New Journey makes them (politics.model and economy.model living), four seeds each, with two players in the
# world (tests/players/same_history.txt: a ruler's war, a lord's year of deeds and his plot):
#   1. run twice, on 1 thread and on 8: the same hash at year 12 and the same save, byte for byte;
#   2. saved at year 6 (between them the saves must hold open wars and open plots with a player in each), loaded in a
#      fresh process and played on: the same hash and the same save, byte for byte;
#   3. one deed changed by a single sack of grain gives another history (so equal hashes mean something).
#   bash tests/same_history.sh            the test
#   bash tests/same_history.sh --plant    planted fault: the loaded journey forgets that one sack; must FAIL
set -u
cd "$(dirname "$0")/.."
make -s -j"${JOBS:-2}" build/linux/chronicle_cli >/dev/null || { echo "same_history: build FAILED"; exit 1; }
CLI=./build/linux/chronicle_cli
PLY=tests/players/same_history.txt
Y=12
T=$(mktemp -d); trap 'rm -rf "$T"' EXIT
sed 's/^y5+2880 1 deed_deliver 3 s1 0 200$/y5+2880 1 deed_deliver 3 s1 0 201/' $PLY > "$T/other.txt"
cmp -s $PLY "$T/other.txt" && { echo "FAIL: the changed deed was not found in $PLY"; exit 1; }
SAVED_WITH=$PLY; [ "${1:-}" = "--plant" ] && SAVED_WITH="$T/other.txt"
LIV="--set politics.model=living --set economy.model=living"
fail=0; war=0; plot=0; n=0
end() { grep "^year=$Y " "$1" | awk '{print $3}'; }
one() {  # preset seed
  local d="$T/$1_$2" p="--preset ../data/config/presets/$1.json --seed $2 --years $Y --hash --quiet $LIV"; mkdir -p "$d"
  $CLI $p --summary --threads 1 --players $PLY --save-at $Y:"$d/a.sav" > "$d/a.txt" 2>&1
  $CLI $p --threads 8 --players $PLY --save-at $Y:"$d/b.sav" > "$d/b.txt" 2>&1
  $CLI $p --threads 2 --players "$T/other.txt" > "$d/o.txt" 2>&1
  $CLI --preset ../data/config/presets/$1.json --seed $2 --years 6 --quiet --open $LIV --threads 2 --players "$SAVED_WITH" --save-at 6:"$d/k.sav" > "$d/k.txt" 2>&1
  $CLI --load "$d/k.sav" --schema ../data/config/schema.json --years $Y --hash --quiet --threads 2 --players $PLY --save-at $Y:"$d/c.sav" > "$d/c.txt" 2>&1
}
for p in ../data/config/presets/*.json; do for s in 1 3 5 7; do
  one "$(basename $p .json)" $s &
  [ $(jobs -rp | wc -l) -ge "${JOBS:-2}" ] && wait -n
done; done
wait
for p in ../data/config/presets/*.json; do for s in 1 3 5 7; do
  name=$(basename $p .json); d="$T/${name}_$s"; n=$((n+1)); bad=""
  a=$(end "$d/a.txt"); b=$(end "$d/b.txt"); c=$(end "$d/c.txt"); o=$(end "$d/o.txt")
  [ -n "$a" ] || bad="$bad no-hash"
  [ "$a" = "$b" ] && cmp -s "$d/a.sav" "$d/b.sav" || bad="$bad again-on-8-threads($b)"
  [ "$a" = "$c" ] && cmp -s "$d/a.sav" "$d/c.sav" || bad="$bad across-the-save($c)"
  [ -n "$o" ] && [ "$a" != "$o" ] || bad="$bad blind-to-a-deed"
  k=$(grep '^open:' "$d/k.txt")
  [[ "$k" =~ realm\ at\ war\ ([0-9]+),\ players\ in\ a\ plot\ ([0-9]+) ]] || bad="$bad no-state-at-the-save"
  (( ${BASH_REMATCH[1]:-0} > 0 )) && war=$((war+1)); (( ${BASH_REMATCH[2]:-0} > 0 )) && plot=$((plot+1))
  if [ -z "$bad" ]; then echo "PASS [$name seed $s] $a (saved with ${k#open: })"; else echo "FAIL [$name seed $s] $a:$bad"; fail=1; fi
done; done
(( war >= 3 && plot >= 3 )) && echo "PASS [saves in mid-war $war, in mid-plot $plot of $n]" || { echo "FAIL [saves in mid-war $war, in mid-plot $plot of $n: want 3 of each]"; fail=1; }
# Governments (politics.government_mix) are part of what is saved: the free cities are free cities, the old empire is one crown.
free=$(cat "$T"/free_cities_*/a.txt | grep -cE '^  the (Free City|Republic) of ')
crown=$(cat "$T"/old_empire_*/a.txt | grep -cE '^  the Empire of ')
(( free >= 4 && crown >= 1 )) && echo "PASS [governments: $free free cities and republics in free_cities, $crown empires in old_empire]" || { echo "FAIL [governments: $free / $crown]"; fail=1; }
[ $fail = 0 ] && echo "same_history: ok" || echo "same_history: FAIL"
exit $fail
