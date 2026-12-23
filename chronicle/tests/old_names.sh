#!/bin/bash
# A world from before 2026-12-23 keeps every name it has (cloud PR). Since then a new world under politics.model=living
# names its realms and people by its make-up as well as its seed, and only a first realm holding half the towns is an
# Empire (FF_KINGDOM, worldgen.cpp). Both live in what the save stores, so an older save must read as it always did:
#   tests/saves/pre_names_free_cities_y6.sav.gz   Free Cities, seed 11, year 6, as New Journey made it before (built from
#   cb5c70ed0), and the M4 save of a classic world; the realms and rulers each names, against tests/saves/*.names,
#   written by that same older build.
# And the change is there: a new world of that seed has other names, and no Empire over a handful of towns.
#   bash tests/old_names.sh [--plant]    --plant reads the new world in the old one's place; must FAIL
set -u
cd "$(dirname "$0")/.."
make -s -j"${JOBS:-2}" build/linux/chronicle_cli >/dev/null || { echo "old_names: build FAILED"; exit 1; }
CLI=${CLI:-./build/linux/chronicle_cli}
T=$(mktemp -d); trap 'rm -rf "$T"' EXIT
names() { grep '^  the ' | sed -E 's/ {2,}settlements.*  ruler / | /; s/^ +//'; }
fail=0
NEW="--preset ../data/config/presets/free_cities.json --seed 11 --quiet --set politics.model=living --set economy.model=living"
$CLI $NEW --years 6 --summary --save-at 6:"$T/new.sav" 2>/dev/null | names > "$T/new.txt"
for s in pre_names_free_cities_y6:6 pre_m4_old_empire_y10:10; do
  n=${s%%:*}; y=${s##*:}
  gunzip -c tests/saves/$n.sav.gz > "$T/$n.sav"
  [ "${1:-}" = "--plant" ] && cp "$T/new.sav" "$T/$n.sav"
  $CLI --load "$T/$n.sav" --schema ../data/config/schema.json --years $y --quiet --summary 2>/dev/null | names > "$T/$n.txt"
  if [ "${1:-}" = "--write" ]; then cp "$T/$n.txt" tests/saves/$n.names; fi
  if [ -s "$T/$n.txt" ] && cmp -s "$T/$n.txt" tests/saves/$n.names; then echo "PASS [$n keeps its names] $(head -1 "$T/$n.txt")"
  else echo "FAIL [$n]"; diff tests/saves/$n.names "$T/$n.txt" | head -4; fail=1; fi
done
if [ -s "$T/new.txt" ] && ! grep -q '^the Empire' "$T/new.txt" && ! grep -qxFf tests/saves/pre_names_free_cities_y6.names "$T/new.txt"; then
  echo "PASS [a new world of that seed has names of its own] $(head -1 "$T/new.txt")"; else echo "FAIL [new names]"; cat "$T/new.txt"; fail=1; fi
[ $fail = 0 ] && echo "old_names: ok" || echo "old_names: FAIL"
exit $fail
