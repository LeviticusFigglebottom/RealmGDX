#!/bin/bash
# M3: the MinGW DLL's SiteDescriptor JSON (tests/out/godot_sites.txt, from tests/godot_site/site_check.gd) must be
# byte-identical to the Linux CLI's for the same world and history (control and the y20 fire nudge).
cd "$(dirname "$0")/.."
F=tests/out/godot_sites.txt; CLI=./build/linux/chronicle_cli; P=../data/config/presets/old_empire.json
[ -s $F ] || { echo "DLL sites: MISSING ($F)"; exit 1; }
grep -q '^ERROR' $F && { echo "DLL site run errored: $(grep '^ERROR' $F | head -2)"; exit 1; }
fail=0
$CLI --preset $P --seed 1 --years 40 --quiet --site s4 --json 2>/dev/null | tail -1 > tests/out/sites_cli_ctl.json
$CLI --preset $P --seed 1 --years 40 --quiet --site s4 --json --ignite s4@10368001:200:6 2>/dev/null | tail -1 > tests/out/sites_cli_ign.json
for m in CTL IGN; do
  lc=$(echo $m | tr A-Z a-z)
  if cmp -s <(grep "^$m " $F | head -1 | cut -c5- | tr -d '\r') tests/out/sites_cli_$lc.json; then
    echo "SiteDescriptor $m: Linux CLI vs MinGW DLL IDENTICAL ($(wc -c < tests/out/sites_cli_$lc.json) bytes)"
  else echo "SiteDescriptor $m: Linux CLI vs MinGW DLL MISMATCH"; fail=1; fi
done
cmp -s tests/out/sites_cli_ctl.json tests/out/sites_cli_ign.json && { echo "control and fire runs are identical (the nudge had no effect)"; fail=1; }
grep '^DICT' $F | tr -d '\r'
[ "$(grep -c '^DICT .* MATCH' $F)" = 2 ] || { echo "DLL Dictionary vs JSON: MISMATCH"; fail=1; }
grep '^BADIGN' $F | tr -d '\r'
grep -q '^BADIGN refused 4 of 4, valid accepted true' $F || { echo "DLL debug_ignite with a bad id: not refused"; fail=1; }
exit $fail
