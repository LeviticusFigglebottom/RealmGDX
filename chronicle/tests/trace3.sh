#!/bin/bash
# Dev helper: per-decade realm trace for seeds 1-3 (args: years [extra args...])
cd "$(dirname "$0")/.."
Y=${1:-150}; shift
for s in 1 2 3; do
  ./build/linux/chronicle_cli --preset ../data/config/presets/old_empire.json --seed $s --years $Y --trace --summary --threads 1 "$@" 2>&1 \
    | grep -E 'trace|MUTINY|summary|population|settlements  |perf|chronicle_cli'
done
