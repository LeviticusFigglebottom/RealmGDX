#!/usr/bin/env bash
# probes.sh REPO OUT : headless overhaul probes + run_checks report-only
REPO=$1; OUT=$2; G="${REALMGDX_CLOUD_CACHE:-/home/user/.cache/realmgdx-cloud}/godot/godot"
mkdir -p "$OUT/terrain"; ud=$(mktemp -d "${TMPDIR:-/tmp}/gt2_ud.XXXXXX")
cd "$REPO"
for p in "gear_clearance_probe.gd out=$OUT/gear_clearance.json" "terrain_dump_probe.gd out=$OUT" "world_layout_probe.gd out=$OUT/world_layout.json"; do
  set -- $p; t0=$(date +%s)
  XDG_DATA_HOME=$ud timeout -k 10 900 nice -n 5 "$G" --headless --path game --script res://tests/overhaul_checks/$1 -- "$2" > "$OUT/${1%.gd}.log" 2>&1; echo "$1 rc=$? $(( $(date +%s)-t0 )) s" >> "$OUT/probes.txt"
done
python3 -I -B tools/overhaul_checks/run_checks.py --probe-dir "$OUT" --out "$OUT/report" > "$OUT/run_checks.log" 2>&1; echo "run_checks rc=$?" >> "$OUT/probes.txt"
rm -rf "$ud"; echo DONE >> "$OUT/probes.txt"
