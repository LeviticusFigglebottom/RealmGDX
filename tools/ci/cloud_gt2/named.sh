#!/usr/bin/env bash
# named.sh REPO OUT JOBS name... : run named Godot suites (CI row if present, else res:// path found by file name)
REPO=$1; OUT=$2; JOBS=$3; shift 3
mkdir -p "$OUT/logs"; : > "$OUT/list.txt"
bash "$REPO/tools/ci/run_godot_headless_ci.sh" --list --profile full | grep -E '^GODOT' > "$OUT/ci.txt"
for n in "$@"; do
  row=$(awk -v n="$n" '$2==n' "$OUT/ci.txt" | head -1)
  if [ -n "$row" ]; then echo "$row" | awk '{print $1, $2, $3}' >> "$OUT/list.txt"
  else p=$(cd "$REPO/game" && find . -path ./.godot -prune -o -name "$n.gd" -print | head -1)
    if [ -n "$p" ]; then echo "GODOT/direct $n res://${p#./}" >> "$OUT/list.txt"; else echo "MISSING $n -" >> "$OUT/list.txt"; fi
  fi
done
: > "$OUT/results.tsv"
runone() {
  set -- $1; kind=$1; name=$2; payload=$3; log="$OUT/logs/$name.log"
  if [ "$kind" = MISSING ]; then printf '%s\t%s\tNA\t0\t0\t0\n' "$name" "$kind" >> "$OUT/results.tsv"; return; fi
  ud=$(mktemp -d "${TMPDIR:-/tmp}/gt2_ud.XXXXXX"); t0=$(date +%s.%N)
  (cd "$REPO" && XDG_DATA_HOME=$ud timeout -k 10 900 "${REALMGDX_CLOUD_CACHE:-/home/user/.cache/realmgdx-cloud}/godot/godot" --headless --path "$REPO/game" --script "$payload") >"$log" 2>&1 </dev/null; rc=$?
  secs=$(awk -v a="$t0" -v b="$(date +%s.%N)" 'BEGIN{printf "%.1f", b-a}'); rm -rf "$ud"
  printf '%s\t%s\t%s\t%s\t%s\t%s\n' "$name" "$kind" "$rc" "$secs" "$(grep -c 'SCRIPT ERROR' "$log")" "$(grep -c 'leaked at exit' "$log")" >> "$OUT/results.tsv"
}
export -f runone; export OUT REPO
tr '\n' '\0' < "$OUT/list.txt" | xargs -0 -P "$JOBS" -I{} bash -c 'runone "$@"' _ {}
echo DONE > "$OUT/DONE"
