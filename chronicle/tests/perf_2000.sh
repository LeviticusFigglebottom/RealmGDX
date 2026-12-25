#!/bin/bash
# S8 re-profile at 2,000 settlements (world.size_km 28.3 -> 2,000 expected), 20 years, per-system profile.
cd "$(dirname "$0")/.."
./build/linux/chronicle_cli --preset ../data/config/presets/old_empire.json --seed 1 --years ${1:-20} --threads ${2:-6} --quiet --profile \
  --set world.size=custom --set world.size_km=28.3 --set perf.max_settlements=5000 --set perf.notable_budget=20000 2>&1 | grep -E 'chronicle_cli|profile|perf'
