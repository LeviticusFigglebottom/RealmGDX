#!/bin/bash
# P1 perf (round ten): game/tools/perf/town_stress.gd in the measuring slot (gdrun.sh -m), from the worktree root:
#   bash tools/perf/town_stress.sh <name> [copies=8] [rides=1,5] [tiers=5] [hour=21] [speed=6] [shots=1]
#   TS_ENV="REALM_MERGED_CRAFT=1" bash tools/perf/town_stress.sh <name> copies=8     (with an env var for Godot)
# Output in .userdata/perf/<name>/ (log.txt, town_stress.json); grep TOWN_STRESS in the log.
set -u
WT=$(pwd)
N=$1; shift
O=$WT/.userdata/perf/$N
rm -rf "$O"; mkdir -p "$O"
OW=$(cygpath -m "$O" 2>/dev/null || echo "$O")
bash ../tools/gdrun.sh -m -t 900 -- bash -c "REALM_REGION=1 ${TS_ENV:-} \"\$GODOT\" --path game --script res://tools/perf/town_stress.gd -- out=$OW --saves-root=$OW/saves --prefs-dir=$OW/prefs $*" > "$O/log.txt" 2>&1
echo "rc=$?" >> "$O/log.txt"
