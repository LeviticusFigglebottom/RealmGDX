#!/bin/bash
# Determinism lint (SIM_CONTRACT §3.3, §14.1, §18): forbidden tokens in the library (comments stripped).
cd "$(dirname "$0")/.."
fail=0
for f in src/*.h src/*.cpp; do
  hits=$(sed -e 's://.*$::' "$f" | grep -nE '\b(float|double)\b|<cmath>|<random>|<chrono>|\brand\(|\bsrand\(|unordered_(map|set)|\btime\(|this_thread::get_id|\b(grain|timber|ore|sword|king|mana|elf)\b')
  if [ -n "$hits" ]; then echo "$f:"; echo "$hits"; fail=1; fi
done
[ $fail = 0 ] && echo "lint: ok (no float/double/cmath/random/chrono/rand/unordered/time/theme nouns in src/)"
exit $fail
