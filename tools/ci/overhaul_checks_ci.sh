#!/bin/bash
# Overhaul quality checks CI wrapper (tools/overhaul_checks/README.md).
#   (1) overhaul_checks pytest suite      always blocking: the checks themselves must work
#   (2) run_checks.py                     the six overhaul gates (rig scale, gear clipping, ground confetti,
#                                         roadside vignettes, draw calls / frame time, UI layout)
# (2) is report-only by default: it writes summary.md / summary.json and exits 0 whatever the results.
#   OVERHAUL_CHECKS_STRICT=1          a FAIL fails the job (turn on once the overhaul makes them pass)
#   OVERHAUL_CHECKS_REQUIRE_PROBES=1  a NEEDS_PC (no Godot probe data) fails the job too; for the PC run
#   OVERHAUL_PROBE_DIR=<dir>          probe output written by tools/overhaul_checks/run_probes.sh
# A crashed check always fails the job.
#
# Nothing is written into the repo: reports go to $OVERHAUL_CHECKS_OUT (default: a fresh /tmp folder),
# bytecode and the pytest cache are switched off.
#
# Usage:  python3 -m pip install -r tools/overhaul_checks/requirements.txt
#         bash tools/ci/overhaul_checks_ci.sh        (from anywhere)
set -u
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
cd "$ROOT"
OUT="${OVERHAUL_CHECKS_OUT:-$(mktemp -d /tmp/overhaul_checks.XXXXXX)}"
mkdir -p "$OUT"
export PYTHONDONTWRITEBYTECODE=1
PY="${PYTHON:-python3}"

echo "== environment"
echo "python:  $($PY --version 2>&1)"
echo "commit:  $(git -C "$ROOT" rev-parse --short HEAD 2>/dev/null || echo unknown)"
echo "out:     $OUT"
echo "strict:  ${OVERHAUL_CHECKS_STRICT:-0}   require probes: ${OVERHAUL_CHECKS_REQUIRE_PROBES:-0}   probes: ${OVERHAUL_PROBE_DIR:-none}"

FAILED=()
echo
echo "== overhaul_checks tests"
if ! $PY -B -m pytest -q -p no:cacheprovider tools/overhaul_checks/tests; then
  FAILED+=("overhaul_checks tests")
fi

echo
echo "== overhaul gates"
ARGS=(--out "$OUT")
if [ -n "${OVERHAUL_PROBE_DIR:-}" ]; then
  ARGS+=(--probe-dir "$OVERHAUL_PROBE_DIR")
fi
$PY -I -B tools/overhaul_checks/run_checks.py "${ARGS[@]}"
rc=$?
if [ $rc -ne 0 ]; then
  FAILED+=("overhaul gates (exit $rc)")
fi
if [ -n "${GITHUB_STEP_SUMMARY:-}" ] && [ -f "$OUT/summary.md" ]; then
  cat "$OUT/summary.md" >> "$GITHUB_STEP_SUMMARY"
fi

echo
if [ ${#FAILED[@]} -gt 0 ]; then
  echo "FAILED: ${FAILED[*]}"
  exit 1
fi
echo "OK (gates are report-only unless OVERHAUL_CHECKS_STRICT=1)"
