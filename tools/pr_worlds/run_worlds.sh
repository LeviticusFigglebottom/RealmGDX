#!/usr/bin/env bash
# Cloud PR: plays the worlds side by side, each in its own process with its own user folder, then compares them.
#   bash tools/pr_worlds/run_worlds.sh OUT_DIR [--jobs 2] [--day_s 150] tag:preset:way ...
# SLOT=/path/slot.sh in the environment runs each game through that wrapper (a shared box).
# Default list: the six presets by "The Open World", then the other ways to begin.
set -u
REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
GODOT="${GODOT_EXE:-${REALMGDX_CLOUD_CACHE:-/home/user/.cache/realmgdx-cloud}/godot/godot}"
OUT="$1"; shift
JOBS=2; DAY=150; ROAD=210; DAYS=3; SEED=11; NIGHT=0; LIST=()
while [ $# -gt 0 ]; do case "$1" in --jobs) JOBS="$2"; shift 2;; --day_s) DAY="$2"; shift 2;; --road_s) ROAD="$2"; shift 2;; --days) DAYS="$2"; shift 2;; --seed) SEED="$2"; shift 2;; --night) NIGHT="$2"; shift 2;; *) LIST+=("$1"); shift;; esac; done
[ ${#LIST[@]} -gt 0 ] || LIST=(w1:free_cities:sandbox w2:dark_age:sandbox w3:old_empire:sandbox w4:daggerfall_classic:sandbox \
  w5:shattered_provinces:sandbox w6:frontier_colonies:sandbox b1:old_empire:guided b2:old_empire:ruler b3:old_empire:servant \
  b4:old_empire:trade b5:shattered_provinces:war)
mkdir -p "$OUT/logs"; OUT="$(cd "$OUT" && pwd)"
one() { IFS=: read -r tag preset way <<< "$1"
  local x; x="$(mktemp -d)"
  XDG_DATA_HOME="$x" ${SLOT:-} timeout 3600 "$GODOT" --headless --path "$REPO/game" --script "${SCRIPT_RES:-res://tests/pr/pr_play_worlds.gd}" -- \
    --preset="$preset" --way="$way" --tag="$tag" --out="$OUT" --day_s="$DAY" --road_s="$ROAD" --days="$DAYS" --seed="$SEED" --night="$NIGHT" > "$OUT/logs/$tag.log" 2>&1
  echo "$1 exit $? $(grep -m1 '== DONE' "$OUT/logs/$tag.log")"; rm -rf "$x"; }
export -f one; export SCRIPT_RES="${SCRIPT_RES:-res://tests/pr/pr_play_worlds.gd}" SLOT="${SLOT:-}" REPO GODOT OUT DAY ROAD DAYS SEED NIGHT
printf '%s\n' "${LIST[@]}" | xargs -P "$JOBS" -I{} bash -c 'one {}'
python3 -I -B "$REPO/tools/pr_worlds/compare_worlds.py" --out "$OUT/compare_presets.md" $(ls "$OUT"/w[0-9]*.json 2>/dev/null)
