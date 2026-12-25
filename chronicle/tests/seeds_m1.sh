#!/bin/bash
cd "$(dirname "$0")/.."
P=${1:-../data/config/presets/old_empire.json}
for s in 1 2 3 4 5 6; do ./build/linux/chronicle_cli --preset $P --seed $s --years 100 --quiet --summary --threads 6 2>/dev/null > tests/out/seed_m1_$s.txt &
done; wait
for s in 1 2 3 4 5 6; do echo "seed $s: $(grep '^population' tests/out/seed_m1_$s.txt | sed -E 's/events [0-9]+: //' | cut -c1-200)"; grep -c '^  the' tests/out/seed_m1_$s.txt | sed 's/^/   realms alive: /'; done
