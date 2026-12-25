#!/bin/bash
# Dev helper: wall time for 40 and 400 settlements x 100 years, threads 1 and 8 (args: extra CLI args)
cd "$(dirname "$0")/.."
P=../data/config/presets/old_empire.json
for T in 1 8; do
  echo -n "40 settl t$T:  "; ./build/linux/chronicle_cli --preset $P --seed 1 --years 100 --quiet --threads $T "$@" 2>&1 >/dev/null | grep perf
  echo -n "400 settl t$T: "; ./build/linux/chronicle_cli --preset $P --seed 1 --years 100 --quiet --threads $T --set world.size=custom --set world.size_km=12.65 "$@" 2>&1 >/dev/null | grep perf
done
