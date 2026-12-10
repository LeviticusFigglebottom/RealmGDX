#!/bin/bash
# S13 PractRand test (SIM_CONTRACT §4.1): the counter RNG drawn the five ways the sim draws it
# (tools/rng_stream.cpp). Smoke: 1 GB per mode; nightly: TLMAX=64GB.
# PractRand is not vendored. Build RNG_test (0.94 from sourceforge, or 0.95) once in WSL outside the repo
# (README "PractRand") and set PRACTRAND=/path/to/RNG_test (default ~/practrand_build/RNG_test).
# `cursor` is capped at 32 GB: one RngCursor has a u32 draw counter, so a single cursor repeats after 2^32
# u64 draws (32 GiB). The sim never draws more than a few hundred values from one cursor; past 32 GB the
# harness, not the generator, is what fails.
cd "$(dirname "$0")/.."
PR=${PRACTRAND:-$HOME/practrand_build/RNG_test}; TL=${TLMAX:-1GB}
[ -x "$PR" ] || { echo "practrand: SKIPPED (no RNG_test at $PR)"; exit 0; }
make -s rngstream >/dev/null || exit 1
mkdir -p tests/out/practrand
fail=0
tobytes() { local v=${1%B}; case $v in *K) echo $(( ${v%K} << 10 ));; *M) echo $(( ${v%M} << 20 ));; *G) echo $(( ${v%G} << 30 ));; *T) echo $(( ${v%T} << 40 ));; *) echo $v;; esac; }
for m in cursor keys entities streams seeds; do
  tl=$TL
  [ $m = cursor ] && (( $(tobytes $TL) > (32 << 30) )) && tl=32GB
  ./build/linux/rng_stream $m 1 | "$PR" stdin64 -tlmax $tl -tlmin $tl -multithreaded > tests/out/practrand/$m.txt 2>&1
  anom=$(grep -cE 'FAIL|VERY SUSPICIOUS|suspicious' tests/out/practrand/$m.txt)
  last=$(grep -E '^length=' tests/out/practrand/$m.txt | tail -1)
  if grep -qE 'FAIL' tests/out/practrand/$m.txt; then fail=1; v=FAIL; else v=PASS; fi
  echo "practrand $m: $v ($last; flagged lines $anom)"
done
exit $fail
