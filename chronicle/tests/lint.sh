#!/bin/bash
# Determinism lint (SIM_CONTRACT §3.3, §14.1, §18): forbidden tokens in the library (comments stripped).
cd "$(dirname "$0")/.."
fail=0
for f in src/*.h src/*.cpp; do
  hits=$(sed -e 's://.*$::' "$f" | grep -nE '\b(float|double)\b|<cmath>|<random>|<chrono>|\brand\(|\bsrand\(|unordered_(map|set)|\btime\(|this_thread::get_id|\b(grain|timber|ore|sword|king|mana|elf)\b')
  if [ -n "$hits" ]; then echo "$f:"; echo "$hits"; fail=1; fi
done
# Line endings (verifier 2026-12-11 finding 7): the repo stores LF (.gitattributes `* -text`), so a CRLF file
# shows as a whole-file rewrite in the diff. No CR in the Chronicle sources, scripts or docs.
cr=$(grep -lI $'\r' src/*.h src/*.cpp cli/*.cpp cli/*.h theme/*.h theme/*.cpp gdx/src/* tests/*.sh tests/*.ps1 tests/*.cpp tests/godot_site/*.gd README.md Makefile ../docs/M1_TRACK_S.md ../docs/M4_CHRONICLE.md 2>/dev/null)
if [ -n "$cr" ]; then echo "CRLF line endings in:"; echo "$cr"; fail=1; fi
[ $fail = 0 ] && echo "lint: ok (no float/double/cmath/random/chrono/rand/unordered/time/theme nouns in src/; no CRLF)"
exit $fail
