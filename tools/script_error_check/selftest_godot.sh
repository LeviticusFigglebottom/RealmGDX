#!/usr/bin/env bash
# Self-test of the CI runner's script-error rule with real Godot runs (Linux; needs the Godot binary).
#
# Writes four tiny suites under game/.godot/ci_selftest_<pid>/ (git-ignored, removed at the end), runs them through
# tools/ci/run_godot_headless_ci.sh --extra, and checks the verdicts:
#   se_probe_parse    loads a script with a parse error, then quits 0   -> FAIL (script error, exit 0)
#   se_probe_runtime  hits a runtime script error, then quits 0         -> FAIL (script error, exit 0)
#   se_probe_clean    prints its checks and quits 0                     -> PASS
#   se_probe_failing  quits 1 with no script error                      -> FAIL (exit 1)
# then reruns se_probe_parse with an allow-list row for it (-> PASS) and se_probe_runtime with the same row
# (another suite: -> still FAIL), proving a row is pinned to its suite.
#
# Usage: bash tools/script_error_check/selftest_godot.sh [--godot PATH]      (on the cloud box: through the slot wrapper)
# SELFTEST_TIMEOUT (default 900 s) is the per-run guard; it includes the time a slot wrapper waits for a slot.
set -u
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO="$(cd "$SCRIPT_DIR/../.." && pwd)"
RUNNER="$REPO/tools/ci/run_godot_headless_ci.sh"
GODOT_ARGS=()
[ "${1:-}" = --godot ] && GODOT_ARGS=(--godot "$2")

SUB="ci_selftest_$$"
DIR="$REPO/game/.godot/$SUB"
RES="res://.godot/$SUB"
WORK="$(mktemp -d "${TMPDIR:-/tmp}/se_selftest.XXXXXX")"
trap 'rm -rf "$DIR" "$WORK"' EXIT
mkdir -p "$DIR"

printf 'extends RefCounted\nfunc broken(:\n\tpass\n' > "$DIR/broken.gd"
cat > "$DIR/probe_parse.gd" <<EOF
extends SceneTree
func _init() -> void:
	var s = load("$RES/broken.gd")
	print("PROBE parse: loaded=%s, 1 check, 0 failed" % [s != null])
	quit(0)
EOF
cat > "$DIR/probe_runtime.gd" <<'EOF'
extends SceneTree
func _boom() -> void:
	var n: Object = null
	n.call("nothing")
func _init() -> void:
	_boom()
	print("PROBE runtime: 1 check, 0 failed")
	quit(0)
EOF
cat > "$DIR/probe_clean.gd" <<'EOF'
extends SceneTree
func _init() -> void:
	print("PROBE clean: 1 check, 0 failed")
	quit(0)
EOF
cat > "$DIR/probe_failing.gd" <<'EOF'
extends SceneTree
func _init() -> void:
	print("PROBE failing: 1 check, 1 failed")
	quit(1)
EOF

fails=0
expect() {  # expect LABEL WANT_RC GOT_RC OUTPUT_FILE GREP_PATTERN
  if [ "$3" = "$2" ] && grep -qE -- "$5" "$4"; then echo "selftest ok:   $1"
  else echo "selftest FAIL: $1 (runner exit $3, wanted $2; pattern '$5')"; fails=$((fails + 1)); fi
}
row() { printf '# self-test\n%s\t%s\t%s\n' "$1" "$2" "$3" > "$WORK/allow.txt"; }
runner() {  # runner OUT_NAME SUITE...
  local out="$WORK/$1.txt"; shift
  local ex=() s
  for s in "$@"; do ex+=(--extra "$s=$RES/$s.gd"); done
  bash "$RUNNER" "${GODOT_ARGS[@]}" -q --timeout "${SELFTEST_TIMEOUT:-900}" --logs "$WORK/logs_$RANDOM" "${ex[@]}" > "$out" 2>&1
}

# Rename probes to their suite names so --extra NAME=res://.../NAME.gd lines up.
for p in parse runtime clean failing; do mv "$DIR/probe_$p.gd" "$DIR/se_probe_$p.gd"; done

row none_such 'x' 'empty allow-list for the first pass'
export REALMGDX_CI_SCRIPT_ERROR_ALLOWLIST="$WORK/allow.txt"
runner one se_probe_parse; rc=$?
expect "parse error + exit 0 fails" 1 $rc "$WORK/one.txt" 'FAIL \(script error, exit 0\): se_probe_parse'
runner two se_probe_runtime; rc=$?
expect "runtime script error + exit 0 fails" 1 $rc "$WORK/two.txt" 'FAIL \(script error, exit 0\): se_probe_runtime'
runner three se_probe_clean; rc=$?
expect "clean suite passes" 0 $rc "$WORK/three.txt" 'PASS: se_probe_clean'
runner four se_probe_failing; rc=$?
expect "exit 1 still fails" 1 $rc "$WORK/four.txt" 'FAIL: se_probe_failing \(exit 1'

row se_probe_parse 'Parse Error|Failed to load script' 'self-test: the probe loads a broken script on purpose'
runner five se_probe_parse; rc=$?
expect "allow-list row lets its own suite pass" 0 $rc "$WORK/five.txt" 'PASS: se_probe_parse'
runner six se_probe_runtime; rc=$?
expect "allow-list row does not cover another suite" 1 $rc "$WORK/six.txt" 'FAIL \(script error, exit 0\): se_probe_runtime'

printf 'se_probe_parse\tParse Error\n' > "$WORK/allow.txt"
runner seven se_probe_clean; rc=$?
expect "allow-list row without a reason stops the runner" 2 $rc "$WORK/seven.txt" 'allow-list'

if [ $fails -gt 0 ]; then
  echo "script-error self-test: $fails check(s) failed; runner output:"; for f in "$WORK"/*.txt; do echo "--- $f"; cat "$f"; done
  exit 1
fi
echo "script-error self-test: 7/7 ok"
