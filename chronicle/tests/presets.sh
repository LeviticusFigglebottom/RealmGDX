#!/bin/bash
# Smoke test: every preset runs 100 years and prints its summary.
cd "$(dirname "$0")/.."
for p in ../data/config/presets/*.json; do
  ./build/linux/chronicle_cli --preset $p --seed 1 --years 100 --quiet --summary --threads 8 2>&1 | grep -E 'chronicle_cli|^population|perf' | cut -c1-230
done
