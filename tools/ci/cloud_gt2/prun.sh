#!/usr/bin/env bash
# prun.sh REPO OUTDIR JOBS [profile] [--names-file F]  : parallel runner over the CI list
REPO=$1; OUT=$2; JOBS=$3; PROFILE=${4:-core}; NAMESF=${5:-}
GODOT="${GODOT_EXE:-${REALMGDX_CLOUD_CACHE:-/home/user/.cache/realmgdx-cloud}/godot/godot}"
mkdir -p "$OUT/logs"
bash "$REPO/tools/ci/run_godot_headless_ci.sh" --list --profile "$PROFILE" | grep -E '^(PY|GODOT)' > "$OUT/list.txt"
if [ -n "$NAMESF" ]; then grep -wFf "$NAMESF" "$OUT/list.txt" > "$OUT/list2.txt"; mv "$OUT/list2.txt" "$OUT/list.txt"; fi
: > "$OUT/results.tsv"
runone() {
  line="$1"; kind=$(awk '{print $1}' <<<"$line")
  if [ "$kind" = PY ]; then name=$(cut -c13-54 <<<"$line" | sed 's/ *$//'); payload=$(cut -c56- <<<"$line")
  else name=$(awk '{print $2}' <<<"$line"); payload=$(awk '{print $3}' <<<"$line"); fi
  log="$OUT/logs/$(tr -c 'A-Za-z0-9_.\n-' '_' <<<"$name").log"; ud=$(mktemp -d "${TMPDIR:-/tmp}/gt2_ud.XXXXXX")
  t0=$(date +%s.%N)
  if [ "$kind" = PY ]; then (cd "$REPO" && XDG_DATA_HOME=$ud timeout -k 10 900 python3 $payload) >"$log" 2>&1 </dev/null; rc=$?
  else (cd "$REPO" && XDG_DATA_HOME=$ud timeout -k 10 900 "$GODOT" --headless --path "$REPO/game" --script "$payload") >"$log" 2>&1 </dev/null; rc=$?; fi
  secs=$(awk -v a="$t0" -v b="$(date +%s.%N)" 'BEGIN{printf "%.1f", b-a}')
  rm -rf "$ud"
  se=$(grep -c 'SCRIPT ERROR' "$log"); orph=$(grep -ciE 'orphan|instances leaked|leaked at exit' "$log")
  printf '%s\t%s\t%s\t%s\t%s\t%s\n' "$name" "$kind" "$rc" "$secs" "$se" "$orph" >> "$OUT/results.tsv"
}
export -f runone; export OUT REPO GODOT
# godot suites slowest-first is unknown; run in list order
cat "$OUT/list.txt" | tr '\n' '\0' | xargs -0 -P "$JOBS" -I{} bash -c 'runone "$@"' _ {}
echo DONE > "$OUT/DONE"
