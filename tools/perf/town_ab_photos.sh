#!/bin/bash
# P1 perf (round ten): the merged craft mesher's picture check. settlement_photos.gd of one settlement twice in the
# measuring slot, with REALM_MERGED_CRAFT=1 and without, into .userdata/perf/<name>_{on,off}/; compare the PNGs after.
#   bash tools/perf/town_ab_photos.sh <name> <env that turns it off, e.g. REALM_NO_VARIANTS=1> [only=hamlet_2] [hours=12] [tiers=3,5]
set -u
WT=$(pwd)
N=$1; OFF=$2; shift 2
for mode in off on; do
  O=$WT/.userdata/perf/${N}_$mode
  rm -rf "$O"; mkdir -p "$O"
  OW=$(cygpath -m "$O" 2>/dev/null || echo "$O")
  ENVV=""; [ $mode = off ] && ENVV="$OFF"
  bash ../tools/gdrun.sh -w -t 600 -- bash -c "REALM_REGION=1 $ENVV \"\$GODOT\" --path game --script res://world/settlement/tools/settlement_photos.gd -- out=$OW --saves-root=$OW/saves --prefs-dir=$OW/prefs $*" > "$O/log.txt" 2>&1
  echo "rc=$?" >> "$O/log.txt"
done
