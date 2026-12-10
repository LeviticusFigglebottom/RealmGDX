#!/bin/bash
# Compare the Godot/MinGW-DLL hash lines (tests/out/godot_dll_hashes.txt, from spikes/chronicle_view/hash_check.gd)
# with the Linux CLI goldens (tests/goldens/*.golden). Fails on any mismatch, a missing/errored file or a
# DLL save/load round-trip MISMATCH.
cd "$(dirname "$0")/.."
F=tests/out/godot_dll_hashes.txt; fail=0; n=0
[ -s $F ] || { echo "DLL hashes: MISSING ($F)"; exit 1; }
grep -q '^ERROR' $F && { echo "DLL run errored: $(grep '^ERROR' $F | head -2)"; exit 1; }
for g in tests/goldens/*.golden; do
  name=$(basename $g .golden)
  if diff <(awk -v p="# $name" '$0==p{f=1;next} /^#/{f=0} f' $F | tr -d '\r') $g >/dev/null; then n=$((n+$(wc -l < $g))); else echo "DLL vs CLI MISMATCH: $name"; fail=1; fi
done
grep roundtrip $F | tr -d '\r'
grep roundtrip $F | grep -q ' MATCH' || { echo "DLL save/load round-trip: MISMATCH"; fail=1; }
grep '^# players' $F | tr -d '\r'
grep '^# players' $F | grep -q ' MATCH' || { echo "DLL players (2 slots, save/load): MISMATCH or missing"; fail=1; }
[ $fail = 0 ] && echo "Linux CLI vs MinGW DLL via Godot: IDENTICAL ($n decade hashes, 6 presets)"
exit $fail
