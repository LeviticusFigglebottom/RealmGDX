#!/bin/bash
# The benchmark ride (game/scenes/bench_ride.gd) in the measuring slot, from the worktree root. Run it for every merge.
#   bash tools/perf/bench_ride.sh <name> [exe=<RealmGDX.exe>] [preset=high] [size=1920x1080]
# Without exe= it runs the project in the editor binary; with it, the exported game (what a player has).
# Report in .userdata/perf/<name>/ (bench.json, log.txt). Read every leg against its own run's `title` leg: that one does
# hardly any work, so its uneven frames are the machine's.
#   python tools/perf/bench_compare.py <old bench.json> <new bench.json>
set -u
WT=$(pwd); N=$1; shift
EXE=""; PRESET=high; SIZE=1920x1080
for a in "$@"; do case "$a" in exe=*) EXE=${a#exe=};; preset=*) PRESET=${a#preset=};; size=*) SIZE=${a#size=};; esac; done
O=$WT/.userdata/perf/$N; rm -rf "$O"; mkdir -p "$O"; OW=$(cygpath -m "$O" 2>/dev/null || echo "$O")
ARGS="-- --bench-ride=$OW/bench.json --bench-preset=$PRESET --bench-size=$SIZE --saves-root=$OW/saves --prefs-dir=$OW/prefs"
if [ -n "$EXE" ]; then RUN="\"$EXE\" $ARGS"; else RUN="\"\$GODOT\" --path game $ARGS"; fi
bash ../tools/gdrun.sh -m -t 700 -- bash -c "REALM_REGION=1 $RUN" > "$O/log.txt" 2>&1
echo "rc=$?" >> "$O/log.txt"
grep -E "BENCH_RIDE|SCRIPT ERROR|rc=" "$O/log.txt"
