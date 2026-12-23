#!/bin/bash
# Standalone Chronicle C++ tests (section 5c of tools/ci/chronicle_ci.sh).
# Every <tests>/<name>_test.cpp must have a non-empty <tests>/<name>.sh runner with at least one command; a
# missing, empty or comment-only runner FAILS (tests/world_sites.sh was emptied by 44465a7c and ran nothing).
# Runners that run_m1.sh already runs are skipped; the rest are run and must exit 0.
# Usage: chronicle_standalone.sh <tests dir> <run_m1.sh> [<log dir>] [--list]
#   --list   check the runners and print RUN/SKIP/FAIL lines only (used by the planted-fault self-test)
set -u
DIR="$1"; M1="$2"; OUT="${3:-$(mktemp -d)}"; LIST=0
[ "${4:-}" = "--list" ] && LIST=1
bad=0; torun=()
for src in "$DIR"/*_test.cpp; do
  [ -e "$src" ] || continue
  name=$(basename "$src" _test.cpp); sh="$DIR/$name.sh"
  if [ ! -s "$sh" ] || ! grep -v '^[[:space:]]*#' "$sh" | grep -q '[^[:space:]]'; then
    echo "FAIL: $name: runner $name.sh missing, empty or without commands"; bad=1; continue
  fi
  if grep -q "tests/$name.sh" "$M1"; then echo "SKIP: $name (run_m1.sh runs it)"; continue; fi
  echo "RUN: $name"; torun+=("$name")
done
[ $LIST = 1 ] && exit $bad
for name in "${torun[@]}"; do
  bash "$DIR/$name.sh" > "$OUT/standalone_$name.txt" 2>&1; st=$?
  echo "  $name: $(tail -n 1 "$OUT/standalone_$name.txt")"
  if [ $st != 0 ]; then echo "FAILED: $name (exit $st, log $OUT/standalone_$name.txt)"; tail -n 20 "$OUT/standalone_$name.txt"; bad=1; fi
done
exit $bad
