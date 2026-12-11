#!/bin/bash
# Gate (S11 round 2 fix pass): a save whose relation (RELN) or fact (INFO) list for one person is over the
# inline cap must FAIL to load (exit != 0, "malformed chunk"), never load a truncated or over-cap list.
# Round 1 (heap lists, no cap) loaded both files with exit 0, so this gate fails there. The unmodified save
# must still load and reach the same y50 hashes as the straight run (control).
# CLI=<binary> overrides the binary (to show the fail-before on an older build).
cd "$(dirname "$0")/.."
CLI=${CLI:-./build/linux/chronicle_cli}; P=../data/config/presets/old_empire.json; S=../data/config/schema.json
O=tests/out/overcap; mkdir -p $O; rc=0
./build/linux/chronicle_cli --preset $P --seed 1 --years 50 --hash --quiet --save-at 40:$O/y40.sav 2>/dev/null | grep '^year=' > $O/straight.txt
for w in INFO RELN; do
  python3 tests/overcap.py $O/y40.sav $w $O/y40_$w.sav > $O/build_$w.txt || { echo "overcap $w: could not build the over-cap save"; rc=1; continue; }
  out=$($CLI --load $O/y40_$w.sav --schema $S --years 50 --hash --quiet 2>&1); lrc=$?
  if (( lrc != 0 )) && echo "$out" | grep -q "malformed chunk $w"; then echo "overcap $w ($(cat $O/build_$w.txt)): REJECTED (exit $lrc, malformed chunk $w)"
  else echo "overcap $w ($(cat $O/build_$w.txt)): LOADED (exit $lrc) -- FAILED"; rc=1; fi
done
$CLI --load $O/y40.sav --schema $S --years 50 --hash --quiet 2>/dev/null | grep '^year=50 ' > $O/load.txt
if [ -s $O/load.txt ] && cmp -s $O/load.txt <(grep -E '^year=50 ' $O/straight.txt); then echo "overcap control: unmodified y40 save loads, y50 hashes IDENTICAL to the straight run"
else echo "overcap control: MISMATCH or load failure"; rc=1; fi
exit $rc
