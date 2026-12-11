#!/bin/bash
# S13 PractRand test (SIM_CONTRACT §4.1): the counter RNG drawn the five ways the sim draws it
# (tools/rng_stream.cpp). Smoke: TLMAX=1GB per mode (default); nightly: TLMAX=64GB.
# PractRand is not vendored. Build RNG_test (0.94 from sourceforge, or 0.95) once in WSL outside the repo
# (README "PractRand") and set PRACTRAND=/path/to/RNG_test (default ~/practrand_build/RNG_test).
#
# Checkpoints double from TLMIN to TLMAX (PractRand reports at TLMIN, 2*TLMIN, ... TLMAX), so a run shows
# how a flag develops with length instead of one verdict at the end. TLMIN defaults to 128MB and drops to
# TLMAX/8 when TLMAX is not above it. Lengths are a number with KB/MB/GB/TB (TLMAX=64GB TLMIN=1GB) and are
# rounded down to a power of two.
#
# Every result line PractRand flags is counted by level, over all checkpoints: FAIL, very suspicious,
# suspicious, mildly suspicious and unusual. PractRand prints "unusual" for 1 < |log p| <= 2 and does not
# call it an anomaly; we count it so that a drift shows up across nightly runs. Only FAIL (or no result)
# fails the script. Per-mode outputs go to tests/out/practrand/<mode>.txt, and a timestamped summary with
# every flagged line to tests/out/practrand/run.log.
#
# `cursor` is capped at 32 GB: one RngCursor has a u32 draw counter, so a single cursor repeats after 2^32
# u64 draws (32 GiB). The sim never draws more than a few hundred values from one cursor; past 32 GB the
# harness, not the generator, is what fails.
cd "$(dirname "$0")/.."
PR=${PRACTRAND:-$HOME/practrand_build/RNG_test}; TL=${TLMAX:-1GB}; TLMIN=${TLMIN:-128MB}
[ -x "$PR" ] || { echo "practrand: SKIPPED (no RNG_test at $PR)"; exit 0; }
tobytes() { local v=${1%B}; case $v in *K) echo $(( ${v%K} << 10 ));; *M) echo $(( ${v%M} << 20 ));; *G) echo $(( ${v%G} << 30 ));; *T) echo $(( ${v%T} << 40 ));; *) echo $v;; esac; }
log2() { local n=$1 k=0; while (( n > 1 )); do n=$(( n >> 1 )); k=$(( k + 1 )); done; echo $k; }
for v in "$TL" "$TLMIN"; do
  [[ $v =~ ^[0-9]+[KMGT]B?$ ]] && (( $(tobytes "$v") >= 1024 )) || { echo "practrand: bad length '$v' (use e.g. 256MB, 1GB, 64GB)"; exit 2; }
done
make -s rngstream >/dev/null || exit 1
OUT=tests/out/practrand; mkdir -p $OUT
LOG=$OUT/run.log; : > $LOG
log() { echo "$*" | tee -a $LOG; }
log "practrand start $(date -u '+%Y-%m-%dT%H:%M:%SZ'): $PR, TLMAX=$TL, TLMIN=$TLMIN"
fail=0
for m in cursor keys entities streams seeds; do
  tl=$(tobytes "$TL")
  [ $m = cursor ] && (( tl > (32 << 30) )) && tl=$(( 32 << 30 ))
  tmin=$(tobytes "$TLMIN")
  (( tmin >= tl )) && tmin=$(( tl >> 3 ))
  f=$OUT/$m.txt
  # A bare number is log2(bytes) to RNG_test, so the computed lengths are passed that way.
  ./build/linux/rng_stream $m 1 | "$PR" stdin64 -tlmax "$(log2 $tl)" -tlmin "$(log2 $tmin)" -multithreaded > $f 2>&1
  prc=${PIPESTATUS[1]}
  nfail=$(grep -c 'FAIL' $f)
  nvs=$(grep -ciE 'very suspicious' $f)
  ns=$(grep -E 'suspicious' $f | grep -viE 'very suspicious|mildly suspicious' | grep -c .)
  nms=$(grep -c 'mildly suspicious' $f)
  nun=$(grep -c 'unusual' $f)
  ncp=$(grep -cE '^length=' $f)
  last=$(grep -E '^length=' $f | tail -1 | sed 's/, time=.*//')
  reached=$(grep -E '^length=' $f | tail -1 | sed -n 's/.*(2^\([0-9]*\) bytes).*/\1/p')
  # RNG_test exits 0 at TLMAX, and also on its first FAIL. A crash, or a run that stops short of TLMAX
  # with no FAIL, is not a pass: 0.94 built with a recent GCC segfaults after the first checkpoint
  # (show_checkpoint() has no return statement; see README "PractRand").
  if (( nfail > 0 )); then fail=1; v=FAIL
  elif (( ncp == 0 )); then fail=1; v="NO RESULT (RNG_test exit $prc)"
  elif (( prc != 0 )) || [ "$reached" != "$(log2 $tl)" ]; then fail=1; v="INCOMPLETE (RNG_test exit $prc, stopped at 2^${reached:-?} bytes)"
  else v=PASS; fi
  log "practrand $m: $v ($last; $ncp checkpoints from 2^$(log2 $tmin) bytes; flagged lines: FAIL $nfail, very suspicious $nvs, suspicious $ns, mildly suspicious $nms, unusual $nun)"
  grep -E 'FAIL|suspicious|unusual' $f | sed "s/^/    $m: /" >> $LOG
done
log "practrand end $(date -u '+%Y-%m-%dT%H:%M:%SZ'): $([ $fail = 0 ] && echo 'ALL PASS' || echo FAILURES)"
exit $fail
