#!/bin/bash
# Per-decade hash goldens (SIM_CONTRACT §16.1): 6 presets x seed 1 x 50 years, one H line per decade.
#   bash tests/goldens.sh          check against tests/goldens/*.golden (exit 1 on any mismatch)
#   bash tests/goldens.sh --bless  rewrite them (log the reason in tests/goldens/CHANGELOG.md!)
# Optional: CLI=path/to/chronicle_cli.exe (e.g. the MinGW build under Wine) to check another binary.
cd "$(dirname "$0")/.."
CLI=${CLI:-./build/linux/chronicle_cli}
G=tests/goldens; mkdir -p tests/out/goldens
fail=0
for p in ../data/config/presets/*.json; do
  name=$(basename $p .json)
  $CLI --preset $p --seed 1 --years 50 --hash --quiet --threads 4 --schema ../data/config/schema.json 2>/dev/null \
    | grep '^year=' | awk '{print $1, $2, $3}' > tests/out/goldens/$name.txt
  if [ "$1" = "--bless" ]; then cp tests/out/goldens/$name.txt $G/$name.golden; echo "blessed $name ($(wc -l < $G/$name.golden) decades)"
  elif diff -q $G/$name.golden tests/out/goldens/$name.txt >/dev/null; then echo "golden $name: OK ($(tail -1 $G/$name.golden))"
  else echo "golden $name: MISMATCH"; diff $G/$name.golden tests/out/goldens/$name.txt | head -4; fail=1; fi
done
exit $fail
