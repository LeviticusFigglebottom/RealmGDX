#!/usr/bin/env bash
# The native libraries under AddressSanitizer + UndefinedBehaviorSanitizer (Linux), for every batch.
#
#   bash tools/ci/sanitizer_run.sh [--repo PATH] [--jobs N] [--core-only | --flow-only] [--settle S] [--plant]
#                                 [--threads] [--suite tests/x/test_y.gd]...
#
# 1. core: chronicle/tests (m4_regressions and every *_test of the Makefile), each its own program.
# 2. flow: chronicle, realm_voxel and realm_figure built with the sanitizers, loaded by the ordinary Godot, and the
#    sequence of game/scenes/release_flow_probe.gd: New Journey, save, title, Continue, title, close.
# Needs a checkout made ready by cloud_linux_toolchain.sh (Godot, godot-cpp, game/bin, imported project).
# The checkout's own libraries are put back at the end, whatever happens. No game of the same checkout may run meanwhile.
# --plant writes one byte behind a block of the Chronicle (in the build's copy, never in the repo): the run must then be red.
#
# --threads: ThreadSanitizer instead of the two: one object of ours written by two threads. Its own builds, only the flow.
#    The engine's locks, semaphores and conditions are seen (they are libpthread's); what it orders by bare atomics alone is
#    not, so a report is read before it is believed: one whose two stacks the engine orders is no race.
# --suite: this suite in place of the sequence, with the sanitized libraries (may stand more than once).
#
# It sees: reads and writes outside a block or into a freed one, double frees and undefined behaviour IN OUR THREE LIBRARIES,
# and in libc calls and frees made by any code. It does NOT see: the engine's own code (the official binary is not
# instrumented), scripts, races as such, leaks, the Windows build, the exported template, or anything only a renderer does.
# Time on four cores: 45 minutes from nothing (godot-cpp is built twice more), about 12 when only our sources changed. 7 GB.
# Exit 0: green. 1: a report, a failed step or a failed suite. 2: could not run.
set -uo pipefail
CACHE="${REALMGDX_CLOUD_CACHE:-/home/user/.cache/realmgdx-cloud}"
REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
JOBS="$(nproc 2>/dev/null || echo 4)"; CORE=1; FLOW=1; SETTLE=8; PLANT=0; THREADS=0; SUITES=(); T=template_debug
while [ $# -gt 0 ]; do
  case "$1" in
    --repo) REPO="$(cd "$2" && pwd)"; shift 2 ;;
    --jobs) JOBS="$2"; shift 2 ;;
    --core-only) FLOW=0; shift ;;
    --flow-only) CORE=0; shift ;;
    --settle) SETTLE="$2"; shift 2 ;;
    --plant) PLANT=1; shift ;;
    --threads) THREADS=1; CORE=0; shift ;;
    --suite) SUITES+=("$2"); CORE=0; shift 2 ;;
    -h|--help) sed -n '2,29p' "$0"; exit 0 ;;
    *) echo "unknown argument: $1" >&2; exit 2 ;;
  esac
done
say() { echo "[sanitizer] $*"; }
die() { echo "[sanitizer] ERROR: $*" >&2; exit 2; }
W="${REALMGDX_SANITIZER_DIR:-$CACHE/sanitizer}"
[ "$THREADS" = 1 ] && W="$W-threads"
if [ "$PLANT" = 1 ]; then   # its own build, begun from the true one where there is one
  [ -d "$W" ] && [ ! -d "$W-planted" ] && cp -a "$W" "$W-planted"
  W="$W-planted"
fi
RUNS="$W/runs"; rm -rf "$RUNS"; mkdir -p "$RUNS"
exec 9>"$W/lock"; flock -n 9 || die "another sanitizer run uses $W"
SAN="-fsanitize=address,undefined"; DEFINES='"ASAN_ENABLED"'
if [ "$THREADS" = 1 ]; then SAN="-fsanitize=thread"; DEFINES='"TSAN_ENABLED"'; fi
red=0

# Only what changed is copied, so a second run builds little.
stage() { mkdir -p "$2"; cp -rpu "$1/." "$2/"; (cd "$2" && find . -type f) | while read -r f; do [ -e "$1/$f" ] || rm -f "$2/$f"; done; }
plant() {   # $1: a source file of the build's copy
  [ "$PLANT" = 1 ] || return 0
  grep -q sanitizer_plant "$1" && return 0
  if [ "$THREADS" = 1 ]; then
    printf '%s\n' '#include <thread>' 'namespace { int sanitizer_plant_n = 0; struct sanitizer_plant { sanitizer_plant() { std::thread t([] { ++sanitizer_plant_n; }); ++sanitizer_plant_n; t.join(); } } planted_; }' >> "$1"
    return 0
  fi
  echo 'namespace { struct sanitizer_plant { sanitizer_plant() { volatile char* p = new char[8]; p[8] = 1; delete[] p; } } planted_; }' >> "$1"
}

core() {
  local c="$W/core/chronicle" t bad=0
  mkdir -p "$W/core"
  mkdir -p "$c"; for t in $(ls "$REPO/chronicle" | grep -vx build); do cp -rpu "$REPO/chronicle/$t" "$c/"; done
  ln -sfn "$REPO/data" "$W/core/data"
  plant "$c/src/save.cpp"
  local tests; tests="build/linux/m4_regressions $(grep -oE '^build/linux/[a-z_0-9]+_test' "$c/Makefile" | sort -u | tr '\n' ' ')"
  # shellcheck disable=SC2086
  (cd "$c" && make -k -j"$JOBS" CXX="g++ $SAN" CXXFLAGS="-O1 -g1 -fno-omit-frame-pointer $SAN" build/linux/chronicle_cli $tests) > "$RUNS/core_make.log" 2>&1 \
    || { tail -20 "$RUNS/core_make.log" >&2; die "the core's suites do not build under the sanitizers"; }
  export ASAN_OPTIONS=detect_leaks=0:strict_string_checks=1 UBSAN_OPTIONS=print_stacktrace=1
  # shellcheck disable=SC2086
  printf '%s\n' $tests | (cd "$c" && RUNS="$RUNS" xargs -P"$JOBS" -I{} bash -c '
    n=$(basename {}); timeout 1800 ./{} > "$RUNS/core_$n.log" 2>&1; rc=$?
    echo "$n $rc $(grep -c "ERROR: AddressSanitizer" "$RUNS/core_$n.log") $(grep -c "runtime error:" "$RUNS/core_$n.log")"') > "$RUNS/core.txt"
  while read -r n rc a u; do
    if [ "$rc$a$u" != 000 ]; then
      bad=$((bad + 1)); say "RED core $n: exit $rc, $a memory, $u undefined"
      grep -m1 -A9 -E "ERROR: AddressSanitizer|runtime error:" "$RUNS/core_$n.log"
    fi
  done < "$RUNS/core.txt"
  say "core: $(wc -l < "$RUNS/core.txt") programs, $bad red"
  [ "$(wc -l < "$RUNS/core.txt")" -ge 2 ] && [ "$bad" = 0 ] || red=1
}

# $1 name, $2 the output's path from the workdir; the workdir is staged.
lib() {
  local w="$W/$1/w"
  if [ ! -d "$w/godot-cpp" ]; then mkdir -p "$w/godot-cpp"; (cd "$CACHE/godot-cpp-src" && git archive --format=tar HEAD) | tar -x -C "$w/godot-cpp"; fi
  cp -f "$REPO/gdx/extension_api.json" "$w/extension_api.json"
  # After the first environment line: every object, godot-cpp's too, is instrumented.
  awk -v s="$SAN" -v def="$DEFINES" '{ print } /^env = SConscript/ && !d { d = 1
    print "env.Append(CPPDEFINES=[" def "], CCFLAGS=[\"" s "\", \"-fno-sanitize=vptr\", \"-fno-omit-frame-pointer\", \"-g1\", \"-O1\"], LINKFLAGS=[\"" s "\"])" }' \
    "$w/SConstruct.repo" > "$w/SConstruct"
  grep -q SAN_ENABLED "$w/SConstruct" || die "$1: the SConstruct has no environment line to add the sanitizers to"
  (cd "$w" && scons -j"$JOBS" platform=linux target=$T custom_api_file=extension_api.json) > "$RUNS/build_$1.log" 2>&1 \
    || { grep -m20 -E 'error' "$RUNS/build_$1.log" >&2; die "$1 does not build under the sanitizers"; }
  [ -f "$w/$2" ] || die "$1: $w/$2 is missing"
  BUILT+=("$w/$2")
}

flow() {
  local godot="$CACHE/godot/godot" bin="$REPO/game/bin" keep="$W/keep" n f
  [ -x "$godot" ] && [ -d "$CACHE/godot-cpp-src" ] || die "no toolchain in $CACHE: run tools/ci/cloud_linux_toolchain.sh first"
  BUILT=()
  local w="$W/chronicle/w"
  stage "$REPO/chronicle/gdx/src" "$w/src"; stage "$REPO/chronicle/theme" "$w/theme"
  mkdir -p "$w/chronicle_src"; cp -pu "$REPO"/chronicle/src/*.h "$REPO"/chronicle/src/*.cpp "$w/chronicle_src/"
  for f in "$w"/chronicle_src/*; do [ -e "$REPO/chronicle/src/$(basename "$f")" ] || rm -f "$f"; done
  sed "s#../src/##" "$REPO/chronicle/cli/pool.h" > "$w/chronicle_src/pool.h"
  plant "$w/chronicle_src/save.cpp"
  cp -f "$REPO/chronicle/gdx/SConstruct" "$w/SConstruct.repo"; lib chronicle "out/chronicle.linux.$T.x86_64.so"
  stage "$REPO/gdx_figure/src" "$W/realm_figure/w/src"; cp -f "$REPO/gdx_figure/SConstruct" "$W/realm_figure/w/SConstruct.repo"
  lib realm_figure "out/realm_figure.linux.$T.x86_64.so"
  stage "$REPO/gdx/src" "$W/realm_voxel/w/src"; cp -f "$REPO/gdx/SConstruct" "$W/realm_voxel/w/SConstruct.repo"
  lib realm_voxel "../game_bin/realm_voxel.linux.$T.x86_64.so"
  # Godot opens libraries with RTLD_DEEPBIND, which the sanitizer refuses: the shim takes the flag away.
  cat > "$W/shim.c" <<'C'
#define _GNU_SOURCE
#include <dlfcn.h>
void *dlopen(const char *p, int f) {
    static void *(*real)(const char *, int);
    if (!real) real = (void *(*)(const char *, int))dlsym(RTLD_NEXT, "dlopen");
    return real(p, f & ~RTLD_DEEPBIND);
}
C
  gcc -shared -fPIC -o "$W/shim.so" "$W/shim.c" -ldl || die "the shim does not build"
  # A run that was killed left the checkout's own libraries in $keep: they go home first.
  if [ -f "$keep/home" ]; then put_back; fi
  rm -rf "$keep"; mkdir -p "$keep"
  for f in "${BUILT[@]}"; do n="$(basename "$f")"; [ -f "$bin/$n" ] || die "$bin/$n is missing: run cloud_linux_toolchain.sh"; cp -p "$bin/$n" "$keep/$n"; done
  echo "$bin" > "$keep/home"
  trap put_back EXIT INT TERM
  for f in "${BUILT[@]}"; do cp -f "$f" "$bin/$(basename "$f")"; done
  if [ ${#SUITES[@]} = 0 ]; then
    run_one flow -- --flow-probe --flow-probe-settle="$SETTLE" --flow-probe-timeout=3000
  else
    for f in "${SUITES[@]}"; do run_one "$(basename "$f" .gd)" --script "res://$f"; done
  fi
}
# $1: a name for the logs, the rest: what the game is told.
run_one() {
  local name="$1" t0=$SECONDS rc steps="" reports=0 f before=()
  shift
  rm -rf "$W/user"; mkdir -p "$W/user"
  local pre="$W/shim.so $(gcc -print-file-name=libasan.so) $(gcc -print-file-name=libubsan.so)"
  # The thread sanitizer's shadow wants the addresses where they are without randomness.
  if [ "$THREADS" = 1 ]; then pre="$W/shim.so $(gcc -print-file-name=libtsan.so)"; before=(setarch -R); fi
  XDG_DATA_HOME="$W/user" \
  ASAN_OPTIONS="detect_leaks=0:detect_odr_violation=0:verify_asan_link_order=0:alloc_dealloc_mismatch=0:quarantine_size_mb=1024:malloc_context_size=30:log_path=$RUNS/${name}_memory" \
  UBSAN_OPTIONS="print_stacktrace=1:log_path=$RUNS/${name}_undefined" \
  TSAN_OPTIONS="halt_on_error=0:exitcode=0:report_signal_unsafe=0:report_thread_leaks=0:report_destroy_locked=0:history_size=4:log_path=$RUNS/${name}_threads" \
    timeout "${SANITIZER_TIMEOUT:-3600}" "${before[@]}" env LD_PRELOAD="$pre" "$CACHE/godot/godot" --headless --path "$REPO/game" "$@" > "$RUNS/$name.log" 2>&1
  rc=$?
  [ "$name" = flow ] && steps="$(grep -o 'REALM_FLOW_PROBE_RESULT.*' "$RUNS/flow.log")"
  for f in "$RUNS/${name}"_memory* "$RUNS/${name}"_undefined* "$RUNS/${name}"_threads*; do
    [ -s "$f" ] || continue
    reports=$((reports + 1)); head -40 "$f"
    [ "$THREADS" = 1 ] && say "$name: $(grep -c '^WARNING: ThreadSanitizer' "$f") report(s), by their last line:" && grep '^SUMMARY' "$f" | sort | uniq -c | sort -rn
  done
  say "$name: exit $rc in $((SECONDS - t0)) s; ${steps:-no result line}; $reports report file(s)"
  if [ "$rc" != 0 ] || [ "$reports" != 0 ] || { [ "$name" = flow ] && [[ "$steps" != *" PASS "* ]]; }; then red=1; tail -5 "$RUNS/$name.log"; fi
}
put_back() {
  local home f; [ -f "$W/keep/home" ] || return 0
  home="$(cat "$W/keep/home")"
  for f in "$W"/keep/*.so; do [ -f "$f" ] && cp -pf "$f" "$home/$(basename "$f")"; done
  rm -f "$W/keep/home"
}

[ "$CORE" = 1 ] && core
[ "$FLOW" = 1 ] && flow
if [ "$red" = 0 ]; then say "GREEN (logs: $RUNS)"; else say "RED (logs: $RUNS)"; fi
exit $red
