#!/bin/bash
# First differing events (all importances) between a base run and the nudged run of one seed.
cd "$(dirname "$0")/.."
P=../data/config/presets/old_empire.json
for s in "$@"; do
  ./build/linux/chronicle_cli --preset $P --seed $s --years 100 --threads 1 --min-importance 0 > /tmp/fb$s.txt 2>/dev/null
  ./build/linux/chronicle_cli --preset $P --seed $s --years 100 --threads 1 --min-importance 0 --nudge ruler:bold:+10@y1 > /tmp/fn$s.txt 2>/dev/null
  echo "== seed $s"
  diff <(grep '^\[' /tmp/fb$s.txt | grep -v NUDGE | sed -E 's/#[0-9]+ +//') <(grep '^\[' /tmp/fn$s.txt | grep -v NUDGE | sed -E 's/#[0-9]+ +//') | grep -E '^[<>]' | head -6 | cut -c1-170
done
