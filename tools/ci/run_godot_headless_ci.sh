#!/usr/bin/env bash
# Linux twin of tools/ci/run_godot_headless_ci.ps1 (strictly headless Godot + Python hygiene runner).
#
# The test list is NOT duplicated here: the $godotSuites (core), the "full" additions and the
# $pythonChecks tables are parsed out of run_godot_headless_ci.ps1 at run time, so adding a row
# to the .ps1 adds it to Linux too.
#
# Pass/fail criteria are the .ps1's: a Godot suite passes when
#   godot --headless --path game --script <res://...>
# exits 0 AND its output has no script-error line (SCRIPT ERROR / Parse Error / Failed to load script /
# Compile Error) that tools/ci/script_error_allowlist.txt does not allow for that suite (a script that fails to compile can leave a
# suite running fewer checks and still exiting 0). A Python check passes when `python3 <args>` (run from the repo
# root) exits 0.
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
#   --extra NAME=SCRIPT  run only this ad-hoc Godot suite (repeatable; the tables are skipped), e.g. the script-error
#                        self-test (tools/script_error_check/selftest_godot.sh)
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
ONLY=()
EXTRA=()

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
    --extra) EXTRA+=("$2"); shift 2 ;;
    -h|--help) sed -n '2,34p' "$0"; exit 0 ;;
    *) echo "unknown argument: $1 (see --help)" >&2; exit 2 ;;
  esac
done
case "$PROFILE" in core|full) ;; *) echo "--profile must be core or full" >&2; exit 2 ;; esac
[ -f "$PS1" ] || { echo "missing $PS1" >&2; exit 2; }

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

# Script errors: a Godot suite that exits 0 but printed SCRIPT ERROR / Parse Error / Failed to load script /
# Compile Error fails, unless tools/ci/script_error_allowlist.txt allows that error for that suite. The rule lives in
# tools/script_error_check/script_error_check.py (shared with the .ps1); a malformed allow-list stops the run here.
# REALMGDX_CI_SCRIPT_ERROR_ALLOWLIST points at another allow-list (the self-test uses it).
SE_CHECK="$REPO/tools/script_error_check/script_error_check.py"
SE_ARGS=(); [ -n "${REALMGDX_CI_SCRIPT_ERROR_ALLOWLIST:-}" ] && SE_ARGS=(--allowlist "$REALMGDX_CI_SCRIPT_ERROR_ALLOWLIST")
python3 -I -B "$SE_CHECK" --validate "${SE_ARGS[@]}" || { echo "fix the script-error allow-list" >&2; exit 2; }
# Prints the script errors of log $1 that suite $2 is not allowed to have.
script_errors() {
  python3 -I -B "$SE_CHECK" --suite "$2" --log "$1" "${SE_ARGS[@]}"
  [ $? -le 1 ] || echo "script_error_check failed on $1"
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
if [ ${#EXTRA[@]} -gt 0 ]; then
  for e in "${EXTRA[@]}"; do
    case "$e" in *=res://*) ;; *) echo "--extra needs NAME=res://script.gd: $e" >&2; exit 2 ;; esac
    KINDS+=(extra); NAMES+=("${e%%=*}"); PAYLOADS+=("${e#*=}")
  done
else
  [ $SKIP_PY = 1 ] || add_rows py
  add_rows core
  [ "$PROFILE" = full ] && add_rows full
fi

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
SE_REPORT=()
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
    cmd=(timeout --kill-after=10 "$TIMEOUT" "$GODOT" --headless --path "$REPO/game" --script "$payload")
  fi
  if [ $QUIET = 1 ]; then
    "${cmd[@]}" > "$log" 2>&1 < /dev/null; rc=$?
  else
    "${cmd[@]}" < /dev/null 2>&1 | tee "$log"; rc=${PIPESTATUS[0]}
  fi
  secs=$(awk -v a="$t0" -v b="$(date +%s.%N)" 'BEGIN{printf "%.1f", b-a}')
  se=""
  [ "$kind" != py ] && se="$(script_errors "$log" "$name")"
  if [ $rc -eq 0 ] && [ -z "$se" ]; then st=PASS; else st=FAIL; failed=$((failed + 1)); fi
  [ $rc -eq 124 ] && st="FAIL (timeout ${TIMEOUT}s)"
  if [ -n "$se" ]; then
    [ $rc -eq 0 ] && st="FAIL (script error, exit 0)"
    n_se=$(printf '%s\n' "$se" | wc -l)
    SE_REPORT+=("$name (exit $rc, $n_se line(s)): $(printf '%s\n' "$se" | head -1)")
    echo "-- script error(s) not in the allow-list:"; printf '%s\n' "$se" | head -5 | sed 's/^/   ! /'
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
if [ ${#SE_REPORT[@]} -gt 0 ]; then
  echo ""
  echo "Script errors (not allowed by tools/ci/script_error_allowlist.txt):"
  printf '  %s\n' "${SE_REPORT[@]}"
fi
echo "$passed/$total passed"
[ $failed -eq 0 ]
