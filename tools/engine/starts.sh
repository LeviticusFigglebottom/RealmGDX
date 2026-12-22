#!/bin/bash
# How often does a packed game die on the way into the village?
#   bash tools/engine/starts.sh <folder with RealmGDX.exe> <times> <log folder> [at once=2]
# Each start: no window, a new valley scene, 400 frames in it, out. Prints how each ended and the total.
set -u
D=$1; N=$2; L=$3; K=${4:-2}; mkdir -p "$L"; L=$(cd "$L" && pwd); cd "$D" || exit 2
one() { local W="$2/run_$1"; mkdir -p "$W"; local w; w=$(cygpath -m "$W" 2>/dev/null || echo "$W")
  REALM_REGION=1 timeout 600 ./RealmGDX.exe --headless --quit-after 400 --log-file "$w/log.txt" -- --scene valley --saves-root "$w/saves" --prefs-dir "$w/prefs" > "$W/out.txt" 2>&1
  local rc=$?; echo "$1 $rc $(date +%T)" >> "$2/ends.txt"; [ $rc = 0 ] && rm -rf "$W"; }
export -f one
: > "$L/ends.txt"
seq 1 "$N" | xargs -P "$K" -I{} bash -c "one {} '$L'" 2>/dev/null
echo "STARTS $(basename "$D"): $(awk '{print $2}' "$L/ends.txt" | sort | uniq -c | awk '{printf "%d ended %s, ", $1, ($2==0 ? "well" : ($2==124 ? "by the clock" : "with "$2))}')"
