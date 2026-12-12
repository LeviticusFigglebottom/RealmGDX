#!/bin/bash
# M4: verify the MinGW GDExtension DLL output (tests/out/godot_m4.txt, from tests/godot_site/m4_check.gd)
# matches the Linux CLI hashes at y0 and y5 and passed every M4 Living Valley view + Deed check.
set -e
cd "$(dirname "$0")/.."
F=tests/out/godot_m4.txt
CLI=./build/linux/chronicle_cli
P=../data/config/presets/old_empire.json
S=../data/config/schema.json
[ -s "$F" ] || { echo "DLL M4: MISSING ($F)"; exit 1; }
grep -q '^ERROR' "$F" && { echo "DLL M4 errored: $(grep '^ERROR' "$F" | head -2)"; exit 1; }
grep -q '^M4_GODOT_DLL: ALL PASS' "$F" || { echo "DLL M4 did not report ALL PASS"; exit 1; }

cli_out=$($CLI --preset "$P" --schema "$S" --seed 1 --years 5 --hash --quiet --threads 4 2>/dev/null)
cli_y0=$(echo "$cli_out" | grep '^year=0 ' | grep -o 'H=0x[0-9a-f]*' | cut -d= -f2)
cli_y5=$(echo "$cli_out" | grep '^year=5 ' | grep -o 'H=0x[0-9a-f]*' | cut -d= -f2)
dll_y0=$(grep '^HASH y0 ' "$F" | tr -d '\r' | cut -d' ' -f3)
dll_y5=$(grep '^HASH y5 ' "$F" | tr -d '\r' | cut -d' ' -f3)

[ -n "$cli_y0" ] && [ "$cli_y0" = "$dll_y0" ] || { echo "DLL M4 y0 MISMATCH: cli=$cli_y0 dll=$dll_y0"; exit 1; }
[ -n "$cli_y5" ] && [ "$cli_y5" = "$dll_y5" ] || { echo "DLL M4 y5 MISMATCH: cli=$cli_y5 dll=$dll_y5"; exit 1; }
echo "M4 MinGW GDExtension DLL vs Linux CLI: IDENTICAL (y0=$dll_y0, y5=$dll_y5)"
grep -E '^(VIEW|ANML|PRICES|CARAVANS|SCHEDULE|DEEDS|M4_GODOT_DLL)' "$F" | tr -d '\r'
