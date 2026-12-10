#!/bin/bash
# S13 PractRand smoke test (SIM_CONTRACT §4.1 provisional): the counter RNG drawn the five ways the sim
# draws it (tools/rng_stream.cpp). Smoke: 1 GB per mode; nightly: TLMAX=32GB.
# PractRand 0.95 is not vendored: build RNG_test once outside the repo (README "PractRand") and set
# PRACTRAND=/path/to/RNG_test (default ~/practrand_build/RNG_test).
cd "$(dirname "$0")/.."
PR=${PRACTRAND:-$HOME/practrand_build/RNG_test}; TL=${TLMAX:-1GB}
[ -x "$PR" ] || { echo "practrand: SKIPPED (no RNG_test at $PR)"; exit 0; }
make -s rngstream >/dev/null || exit 1
mkdir -p tests/out/practrand
fail=0
for m in cursor keys entities streams seeds; do
  ./build/linux/rng_stream $m 1 | "$PR" stdin64 -tlmax $TL -tlmin $TL -multithreaded > tests/out/practrand/$m.txt 2>&1
  anom=$(grep -cE 'FAIL|VERY SUSPICIOUS|suspicious' tests/out/practrand/$m.txt)
  last=$(grep -E '^length=' tests/out/practrand/$m.txt | tail -1)
  if grep -qE 'FAIL' tests/out/practrand/$m.txt; then fail=1; v=FAIL; else v=PASS; fi
  echo "practrand $m: $v ($last; flagged lines $anom)"
done
exit $fail
