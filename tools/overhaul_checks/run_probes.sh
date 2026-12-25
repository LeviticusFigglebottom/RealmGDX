#!/bin/bash
# Runs the Godot probes the overhaul gates need, on the Windows PC (Git Bash), then the gates as hard gates.
#   GODOT=/c/path/to/godot.exe bash tools/overhaul_checks/run_probes.sh [probe_dir]
# probe_dir defaults to a fresh folder under $TMPDIR (never inside the repo). Each probe writes:
#   gear_clearance.json     gear_clearance_probe.gd   (headless)  every weapon and shield through 9 scenarios
#   terrain/*.rvxd          terrain_dump_probe.gd     (headless)  hamlet, region, valley voxel dumps
#   world_layout.json       world_layout_probe.gd     (headless)  valley roads and roadside vignettes
#   ui_layout.json          ui_layout_probe.gd        (window)    HUD, pause and hub screens at 4 resolutions
#   perf_<scene>.json       perf_probe.gd             (window)    1080p draw calls and frame times
# Set the game's graphics preset to High before the perf probe. PERF_SCENES overrides the scene list.
# Then: python run_checks.py --probe-dir <dir> --strict --require-probes (exit 1 = a gate failed or a probe
# produced nothing). Set OVERHAUL_CHECKS_REPORT_ONLY=1 to get the report without failing.
set -u
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
GODOT="${GODOT:-godot}"
PROBES="${1:-$(mktemp -d "${TMPDIR:-/tmp}/overhaul_probes.XXXXXX")}"
PERF_SCENES="${PERF_SCENES:-valley hamlet inn}"
PY="${PYTHON:-python}"
command -v "$PY" >/dev/null 2>&1 || PY=python3
mkdir -p "$PROBES/terrain"
# Godot wants a native path for out= on Windows.
NATIVE="$PROBES"
if command -v cygpath >/dev/null 2>&1; then NATIVE="$(cygpath -m "$PROBES")"; fi

run() {  # run "label" godot-args...
  local label="$1"; shift
  echo "== $label"
  if ! "$GODOT" --path "$ROOT/game" "$@"; then
    echo "!! $label failed (its gate will report NEEDS_PC)"
  fi
}

run "gear clearance" --headless --script res://tests/overhaul_checks/gear_clearance_probe.gd -- "out=$NATIVE/gear_clearance.json"
run "terrain dumps"  --headless --script res://tests/overhaul_checks/terrain_dump_probe.gd -- "out=$NATIVE"
run "world layout"   --headless --script res://tests/overhaul_checks/world_layout_probe.gd -- "out=$NATIVE/world_layout.json"
run "ui layout"      --script res://tests/overhaul_checks/ui_layout_probe.gd -- "out=$NATIVE/ui_layout.json"
for s in $PERF_SCENES; do
  run "perf $s" --script res://tests/overhaul_checks/perf_probe.gd -- "scene=$s" "out=$NATIVE/perf_$s.json" "quality=high"
done

echo "== gates (probes in $PROBES)"
FLAGS=(--strict --require-probes)
if [ "${OVERHAUL_CHECKS_REPORT_ONLY:-0}" = "1" ]; then FLAGS=(); fi
"$PY" -I -B "$ROOT/tools/overhaul_checks/run_checks.py" --probe-dir "$PROBES" --out "$PROBES/report" "${FLAGS[@]}"
