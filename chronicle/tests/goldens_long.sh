#!/bin/bash
# goldens-long (SIM_CONTRACT §16.3 nightly): 6 presets x seeds 1-3 x 100 years, one hash line per decade.
#   bash tests/goldens_long.sh [--bless]
cd "$(dirname "$0")/.."
CLI=${CLI:-./build/linux/chronicle_cli}
G=tests/goldens/long; mkdir -p $G tests/out/goldens_long
for p in ../data/config/presets/*.json; do for s in 1 2 3; do
  n=$(basename $p .json)_s$s
  $CLI --preset $p --seed $s --years 100 --hash --quiet --threads 2 --schema ../data/config/schema.json 2>/dev/null \
    | grep '^year=' | awk '{print $1, $2, $3}' > tests/out/goldens_long/$n.txt &
done; wait; done
fail=0; ok=0
for f in tests/out/goldens_long/*.txt; do
  n=$(basename $f .txt)
  if [ "$1" = "--bless" ]; then cp $f $G/$n.golden
  elif diff -q $G/$n.golden $f >/dev/null 2>&1; then ok=$((ok+1))
  else echo "golden-long $n: MISMATCH"; fail=1; fi
done
[ "$1" = "--bless" ] && echo "blessed $(ls $G | wc -l) long goldens" || echo "goldens-long: $ok/18 OK (6 presets x seeds 1-3 x 100 y, 11 decades each)"
exit $fail
