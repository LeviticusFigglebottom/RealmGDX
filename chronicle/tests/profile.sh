#!/bin/bash
# Dev helper: per-system pass costs for 40 and 400 settlements (threads 1 and 8).
cd "$(dirname "$0")/.."
P=../data/config/presets/old_empire.json
for T in 1 8; do
  echo "-- 40 settlements, threads $T";  ./build/linux/chronicle_cli --preset $P --seed 1 --years 100 --quiet --threads $T --profile 2>&1 | grep -E 'profile|perf'
  echo "-- 400 settlements, threads $T"; ./build/linux/chronicle_cli --preset $P --seed 1 --years 100 --quiet --threads $T --profile --set world.size=custom --set world.size_km=12.65 2>&1 | grep -E 'profile|perf'
done
