#!/usr/bin/env bash
# Is a suite red by chance? Plays ONE Godot test many times in three ways and says which rows changed.
#
#   bash tools/ci/by_chance.sh <res://...test.gd | file.gd> [--runs N] [--ways plain,slow,hurried] [--env K=V]... [--out DIR]
#
#   plain     as the gate plays it (with the --fixed-fps its own usage line asks for)
#   slow      --max-fps 12: long frames on the real clock, as on a box with other games beside it
#   hurried   --fixed-fps 60: the game's clock runs ahead of (or behind) the wall's; what waits by the wall's clock shows itself
#
# The world's seed is the test's own and the same in every run, so a row that changes hangs on time, on order or on a draw
# nobody seeded. Every run has its own XDG_DATA_HOME. At most BY_CHANCE_SLOTS (2) games run at once on this box, over all
# callers (flock). Exit 0: every row had one answer in all runs (all green or all red); 1: some row turned; 2: usage.
set -euo pipefail
REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
CACHE="${REALMGDX_CLOUD_CACHE:-/home/user/.cache/realmgdx-cloud}"
GODOT="${GODOT:-$CACHE/godot/godot}"
RUNS=10 WAYS="plain,slow,hurried" OUT="" SUITE="" LIMIT="${BY_CHANCE_TIMEOUT:-1500}" SLOTS="${BY_CHANCE_SLOTS:-2}"
ENVS=()
while [ $# -gt 0 ]; do
  case "$1" in
    --runs) RUNS="$2"; shift 2 ;;
    --ways) WAYS="$2"; shift 2 ;;
    --env) ENVS+=("$2"); shift 2 ;;
    --out) OUT="$2"; shift 2 ;;
    -h|--help) sed -n '2,14p' "$0"; exit 0 ;;
    -*) echo "unknown argument: $1" >&2; exit 2 ;;
    *) SUITE="$1"; shift ;;
  esac
done
[ -n "$SUITE" ] || { echo "which test? (--help)" >&2; exit 2; }
SUITE="res://${SUITE#res://}"; SUITE="res://${SUITE#res://game/}"
[ -f "$REPO/game/${SUITE#res://}" ] || { echo "no such test: $SUITE" >&2; exit 2; }
[ -x "$GODOT" ] || { echo "no Godot at $GODOT (tools/ci/cloud_linux_toolchain.sh)" >&2; exit 2; }
NAME="$(basename "$SUITE" .gd)"
FPS="$(head -n 80 "$REPO/game/${SUITE#res://}" | grep '^##' | grep -F -- "$NAME.gd" | grep -oE -- '--fixed-fps +[0-9]+' | head -n 1 | grep -oE '[0-9]+$' || true)"
[ -n "$OUT" ] || OUT="$(mktemp -d "${TMPDIR:-/tmp}/by_chance_$NAME.XXXXXX")"
mkdir -p "$OUT" "$CACHE/slots"
IFS=, read -r -a WAY <<< "$WAYS"
for w in "${WAY[@]}"; do case "$w" in plain|slow|hurried) ;; *) echo "no such way: $w" >&2; exit 2 ;; esac; done

one() {  # number, way
  local n="$1" way="$2" flags=() home log rc=0 fd got="" i t0
  case "$way" in plain) [ -n "$FPS" ] && flags=(--fixed-fps "$FPS") ;; slow) flags=(--max-fps 12) ;; hurried) flags=(--fixed-fps 60) ;; esac
  while [ -z "$got" ]; do
    for ((i = 0; i < SLOTS; i++)); do
      exec {fd}>"$CACHE/slots/$i"
      if flock -n "$fd"; then got=1; break; fi
      exec {fd}>&-
    done
    [ -n "$got" ] || sleep 2
  done
  home="$(mktemp -d "${TMPDIR:-/tmp}/by_chance_home.XXXXXX")"; log="$OUT/$(printf %02d "$n")_$way.log"; t0=$SECONDS
  env "${ENVS[@]}" XDG_DATA_HOME="$home" timeout "$LIMIT" "$GODOT" --headless "${flags[@]}" --path "$REPO/game" --script "$SUITE" >"$log" 2>&1 </dev/null || rc=$?   # the game holds the slot too: a killed caller frees it only with its game
  echo "BY_CHANCE rc=$rc seconds=$((SECONDS - t0))" >>"$log"
  rm -rf "$home"; exec {fd}>&-
  echo "$(basename "$log" .log) rc=$rc $((SECONDS - t0)) s"
}
for ((n = 1; n <= RUNS; n++)); do one "$n" "${WAY[$(((n - 1) % ${#WAY[@]}))]}" & done
wait
python3 -I -B "$REPO/tools/ci/by_chance.py" "$OUT"
