#!/usr/bin/env bash
# Linux twin of tools/ci/run_godot_headless_ci.ps1 (strictly headless Godot + Python hygiene runner).
#
# The test list is NOT duplicated here: the $godotSuites (core), the "full" additions and the
# $pythonChecks tables are parsed out of run_godot_headless_ci.ps1 at run time, so adding a row
# to the .ps1 adds it to Linux too.
#
# Pass/fail criteria are the .ps1's: a Godot suite passes when
#   godot --headless --path game --script <res://...>
# exits 0, a Python check passes when `python3 <args>` (run from the repo root) exits 0.
# The .ps1 has no timeout; this runner adds a hang guard (--timeout, default 900 s per test) that
# counts as FAIL (exit 124).
#
# Usage: bash tools/ci/run_godot_headless_ci.sh [options]
#   --list               print the tests that would run and exit
#   --only SUBSTR        run only tests whose name contains SUBSTR (repeatable; also matches the script path)
#   --godot PATH         Godot binary (default: $GODOT_EXE, else ${REALMGDX_CLOUD_CACHE:-/home/user/.cache/realmgdx-cloud}/godot/godot)
#   --profile core|full  core (default) or core + the full-profile suites, like the .ps1's -Profile
#   --skip-python        skip the Python hygiene checks (like -SkipPython)
#   --python EXE         Python interpreter (default python3)
#   --fail-fast          stop at the first failure (like -FailFast)
#   --timeout SECONDS    per-test hang guard (default 900)
#   --logs DIR           keep each test's output in DIR/<name>.log (default: a fresh mktemp dir)
#   -q|--quiet           do not stream test output; print the tail of the log only on failure
#   --allow-script-errors  do not fail a Godot suite that exits 0 but printed "SCRIPT ERROR" (default: it fails)
#
# Fixed frames: a suite whose own usage line (a "##" line in its first 80 that names the file) says "--fixed-fps N" is
# run so, here and in the .ps1. 18 listed suites asked for it and were run without: on a busy machine their time stretched.
#
# User data (user://): Godot's ~/.local/share/godot/app_userdata/<project> is shared by every checkout on
# the machine, so concurrent runs collided (saves, prefs, caches). When XDG_DATA_HOME is unset, each run
# gets its own fresh XDG_DATA_HOME (a mktemp dir, removed at the end). An XDG_DATA_HOME you set is used
# as is; REALMGDX_CI_SHARED_USERDATA=1 opts out (the shared folder, as before).
set -u

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO="$(cd "$SCRIPT_DIR/../.." && pwd)"
PS1="$SCRIPT_DIR/run_godot_headless_ci.ps1"
CACHE="${REALMGDX_CLOUD_CACHE:-/home/user/.cache/realmgdx-cloud}"
GODOT="${GODOT_EXE:-$CACHE/godot/godot}"
PY="python3"
PROFILE="core"
SKIP_PY=0
FAIL_FAST=0
LIST=0
QUIET=0
TIMEOUT=900
LOGS=""
ALLOW_SE=0
ONLY=()

while [ $# -gt 0 ]; do
  case "$1" in
    --list) LIST=1; shift ;;
    --only) ONLY+=("$2"); shift 2 ;;
    --godot) GODOT="$2"; shift 2 ;;
    --profile) PROFILE="$2"; shift 2 ;;
    --skip-python) SKIP_PY=1; shift ;;
    --python) PY="$2"; shift 2 ;;
    --fail-fast) FAIL_FAST=1; shift ;;
    --timeout) TIMEOUT="$2"; shift 2 ;;
    --logs) LOGS="$2"; shift 2 ;;
    -q|--quiet) QUIET=1; shift ;;
    --allow-script-errors) ALLOW_SE=1; shift ;;
    -h|--help) sed -n '2,33p' "$0"; exit 0 ;;
    *) echo "unknown argument: $1 (see --help)" >&2; exit 2 ;;
  esac
done
case "$PROFILE" in core|full) ;; *) echo "--profile must be core or full" >&2; exit 2 ;; esac
[ -f "$PS1" ] || { echo "missing $PS1" >&2; exit 2; }

# The --fixed-fps a suite's own usage line asks for ("" when none).
suite_fps() {
  head -n 80 "$1" 2>/dev/null | grep '^##' | grep -F -- "$(basename "$1")" | grep -oE -- '--fixed-fps +[0-9]+' | head -n 1 | grep -oE '[0-9]+$' || true
}

# Parse the .ps1 tables into lines "KIND<TAB>NAME<TAB>PAYLOAD" (PAYLOAD = res:// script, or the
# python args joined by \x1f). Blocks: `$godotSuites = @(` (core), `$godotSuites += @(` inside
# `if ($Profile -eq "full")` (full), `$pythonChecks = @(` (py). Rows are `@{ Name = "..."; ... }`.
parse_ps1() {
  python3 -I -B - "$PS1" <<'PYEOF'
import re, sys
text = open(sys.argv[1], encoding="utf-8-sig").read().replace("\r\n", "\n")
blocks = [("core", r"^\$godotSuites\s*=\s*@\("), ("full", r"^\s*\$godotSuites\s*\+=\s*@\("), ("py", r"^\$pythonChecks\s*=\s*@\(")]
row_re = re.compile(r'@\{\s*Name\s*=\s*"([^"]+)"\s*;\s*(Script|Args)\s*=\s*(.*?)\s*\}\s*,?\s*$')
found = set()
for kind, start in blocks:
    m = re.search(start, text, re.M)
    if not m:
        sys.exit("cannot find the %s table in run_godot_headless_ci.ps1" % kind)
    found.add(kind)
    for line in text[m.end():].split("\n"):
        s = line.strip()
        if s.startswith(")"):
            break
        if not s or s.startswith("#"):
            continue
        r = row_re.match(s)
        if not r:
            sys.exit("unparsed row in %s table: %s" % (kind, s))
        name, field, val = r.groups()
        if field == "Script":
            v = re.fullmatch(r'"([^"]+)"', val)
            if not v:
                sys.exit("bad Script value: %s" % s)
            payload = v.group(1)
        else:
            v = re.fullmatch(r'@\((.*)\)', val)
            if not v:
                sys.exit("bad Args value: %s" % s)
            payload = "\x1f".join(re.findall(r'"([^"]*)"', v.group(1)))
        print("%s\t%s\t%s" % (kind, name, payload))
PYEOF
}

TABLE="$(parse_ps1)" || { echo "failed to parse $PS1" >&2; exit 2; }

KINDS=() NAMES=() PAYLOADS=()
add_rows() {  # $1 = kind filter
  local kind name payload
  while IFS=$'\t' read -r kind name payload; do
    [ "$kind" = "$1" ] || continue
    if [ ${#ONLY[@]} -gt 0 ]; then
      local hit=0 o
      for o in "${ONLY[@]}"; do case "$name|$payload" in *"$o"*) hit=1 ;; esac; done
      [ $hit = 1 ] || continue
    fi
    KINDS+=("$kind"); NAMES+=("$name"); PAYLOADS+=("$payload")
  done <<< "$TABLE"
}
# Same order as the .ps1: Python checks first, then core suites, then the full-profile suites.
[ $SKIP_PY = 1 ] || add_rows py
add_rows core
[ "$PROFILE" = full ] && add_rows full

if [ $LIST = 1 ]; then
  for i in "${!NAMES[@]}"; do
    k="${KINDS[$i]}"; [ "$k" = py ] && k=PY || k="GODOT/$k"
    printf '%-11s %-42s %s\n' "$k" "${NAMES[$i]}" "${PAYLOADS[$i]//$'\x1f'/ }"
  done
  echo "${#NAMES[@]} tests"
  exit 0
fi
[ ${#NAMES[@]} -gt 0 ] || { echo "no tests selected" >&2; exit 2; }

if [ -z "$LOGS" ]; then LOGS="$(mktemp -d "${TMPDIR:-/tmp}/realmgdx_headless_ci.XXXXXX")"; fi
mkdir -p "$LOGS"
USERDATA_NOTE="shared (REALMGDX_CI_SHARED_USERDATA=1)"
if [ "${REALMGDX_CI_SHARED_USERDATA:-0}" != 1 ]; then
  if [ -z "${XDG_DATA_HOME:-}" ]; then
    XDG_DATA_HOME="$(mktemp -d "${TMPDIR:-/tmp}/realmgdx_ci_userdata.XXXXXX")"
    export XDG_DATA_HOME
    CI_USERDATA_TMP="$XDG_DATA_HOME"
    trap 'rm -rf "$CI_USERDATA_TMP"' EXIT
    USERDATA_NOTE="$XDG_DATA_HOME (this run only)"
  else
    USERDATA_NOTE="$XDG_DATA_HOME (XDG_DATA_HOME)"
  fi
fi
NEED_GODOT=0; for k in "${KINDS[@]}"; do [ "$k" != py ] && NEED_GODOT=1; done
if [ $NEED_GODOT = 1 ] && [ ! -x "$GODOT" ]; then
  echo "Godot not found at $GODOT (run tools/ci/cloud_linux_toolchain.sh, or pass --godot)" >&2; exit 2
fi

echo "=========================================================================="
echo "REALMGDX HEADLESS GODOT + HYGIENE CI (Linux, profile=$PROFILE)"
echo "Godot: $GODOT"
echo "Repo:  $REPO"
echo "Logs:  $LOGS"
echo "User data: $USERDATA_NOTE"
echo "=========================================================================="

declare -a R_STATUS R_RC R_SECS
failed=0
T0=$(date +%s.%N)
cd "$REPO"
for i in "${!NAMES[@]}"; do
  name="${NAMES[$i]}"; kind="${KINDS[$i]}"; payload="${PAYLOADS[$i]}"
  log="$LOGS/$(printf '%s' "$name" | tr -c 'A-Za-z0-9_.-' '_').log"
  echo ""
  t0=$(date +%s.%N)
  if [ "$kind" = py ]; then
    IFS=$'\x1f' read -r -a args <<< "$payload"
    echo "== [PY] $name"
    cmd=(timeout --kill-after=10 "$TIMEOUT" "$PY" "${args[@]}")
  else
    echo "== [GODOT] $name ($payload)"
    fps="$(suite_fps "$REPO/game/${payload#res://}")"
    cmd=(timeout --kill-after=10 "$TIMEOUT" "$GODOT" --headless ${fps:+--fixed-fps "$fps"} --path "$REPO/game" --script "$payload")
  fi
  if [ $QUIET = 1 ]; then
    "${cmd[@]}" > "$log" 2>&1 < /dev/null; rc=$?
  else
    "${cmd[@]}" < /dev/null 2>&1 | tee "$log"; rc=${PIPESTATUS[0]}
  fi
  secs=$(awk -v a="$t0" -v b="$(date +%s.%N)" 'BEGIN{printf "%.1f", b-a}')
  if [ $rc -eq 0 ]; then st=PASS; else st=FAIL; failed=$((failed + 1)); fi
  [ $rc -eq 124 ] && st="FAIL (timeout ${TIMEOUT}s)"
  # Invariant (PC_HANDOFF section 6): 0 SCRIPT ERROR. A suite that exits 0 but printed runtime script errors did not
  # run what it claims (cloud T found 13 hidden in a green test); it fails unless --allow-script-errors.
  if [ $rc -eq 0 ] && [ "$kind" != py ] && [ $ALLOW_SE = 0 ]; then
    se=$(grep -c "^SCRIPT ERROR" "$log" 2>/dev/null); se=${se:-0}
    if [ "$se" -gt 0 ]; then st="FAIL ($se SCRIPT ERROR)"; rc=99; failed=$((failed + 1)); grep -m3 -A1 "^SCRIPT ERROR" "$log" | sed 's/^/   | /'; fi
  fi
  R_STATUS[$i]="$st"; R_RC[$i]=$rc; R_SECS[$i]=$secs
  echo "-- $st: $name (exit $rc, ${secs}s)"
  if [ "$st" != PASS ] && [ $QUIET = 1 ]; then tail -25 "$log" | sed 's/^/   | /'; fi
  if [ "$st" != PASS ] && [ $FAIL_FAST = 1 ]; then break; fi
done

total=${#R_STATUS[@]}
passed=$((total - failed))
elapsed=$(awk -v a="$T0" -v b="$(date +%s.%N)" 'BEGIN{printf "%.1f", b-a}')
echo ""
echo "=========================================================================="
echo "SUMMARY ($passed/$total passed, ${elapsed} s)"
echo "=========================================================================="
printf '%-6s %-42s %-8s %6s %8s\n' Kind Name Status Exit Seconds
for i in "${!R_STATUS[@]}"; do
  k=GODOT; [ "${KINDS[$i]}" = py ] && k=PY
  printf '%-6s %-42s %-8s %6s %8s\n' "$k" "${NAMES[$i]}" "${R_STATUS[$i]%% *}" "${R_RC[$i]}" "${R_SECS[$i]}"
done
echo "$passed/$total passed"
[ $failed -eq 0 ]
