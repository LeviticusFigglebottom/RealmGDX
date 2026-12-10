#!/bin/bash
cd "$(dirname "$0")/.."
for p in ../data/config/presets/*.json; do echo "== $(basename $p)"; ./build/linux/chronicle_cli --preset $p --seed 1 --years 100 --quiet --summary --threads 6 2>/dev/null | grep -E '^chronicle_cli|^population' | cut -c1-420; done
