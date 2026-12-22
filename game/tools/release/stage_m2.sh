#!/bin/bash
# Stages the M2 release ("One Evening at the Inn") from the working tree (Git Bash or WSL, from anywhere):
#   game/tools/release/stage_m2.sh <stage dir> [check]
# 1. copies game/ and data/ into <stage dir> (the export never runs in the repo: it imports and writes .godot/);
# 2. writes export_presets.cfg WITHOUT a BOM (a BOM makes Godot ignore the preset);
# 3. exports the debug build to <stage dir>/_out/REALM_M2.exe (+ .pck and the realm_voxel DLL);
# 4. bundles data/, realm_voxel.gdextension, and M2_PLAYTEST.md into <stage dir>/_out/: the exported game reads
#    data/ BESIDE the exe (game/core/data_root.gd). Before 2026-12-11 it read res://../data, so a zip of _out
#    alone crashed on load;
# 5. zips _out as <stage dir>/REALM_M2.zip (top folder REALM_M2/).
# Handles target paths with spaces. With `check`, the zip is unzipped into an empty folder WITH A SPACE in its
# name ("unzip check") and `--test-sweep minutes=1` runs from there (the data-path + spaced-path gate).
# Release rule (docs/M2_PLAYTEST.md): the zip ships only after the exported build's fall sweep (--test-sweep,
# 3 seeds, 3 min each, under CPU contention) and the walkability + editor gates pass.
set -e
if [ -z "${GODOT:-}" ]; then
  if [ -f "/c/Users/${USERNAME:-$USER}/Tools/godot-4.8-beta5/Godot_v4.8-beta5_win64_console.exe" ]; then
    G="/c/Users/${USERNAME:-$USER}/Tools/godot-4.8-beta5/Godot_v4.8-beta5_win64_console.exe"
  else
    G="/mnt/c/Users/${USERNAME:-$USER}/Tools/godot-4.8-beta5/Godot_v4.8-beta5_win64_console.exe"
  fi
else
  G="$GODOT"
fi
winpath() {
  if command -v cygpath >/dev/null 2>&1; then
    cygpath -w "$1"
  elif command -v wslpath >/dev/null 2>&1; then
    wslpath -w "$1"
  else
    printf '%s' "$1"
  fi
}
if command -v python >/dev/null 2>&1 && python -c "import zipfile" >/dev/null 2>&1; then
  PY=python
else
  PY=python3
fi
PY_IS_WIN=0
"$PY" -c "import sys; sys.exit(0 if sys.platform == 'win32' else 1)" && PY_IS_WIN=1 || true
pypath() {
  if [ "$PY_IS_WIN" = "1" ]; then winpath "$1"; else printf '%s' "$1"; fi
}
REPO="$(cd "$(dirname "$0")/../../.." && pwd)"
S="$1"
[ -z "$S" ] && { echo "usage: stage_m2.sh <stage dir> [check]"; exit 2; }
mkdir -p "$S"
S="$(cd "$S" && pwd)"
rm -rf "$S/game" "$S/data" "$S/_out" "$S/REALM_M2.zip"
cp -r "$REPO/game" "$S/game"
rm -rf "$S/game/.godot"
cp -r "$REPO/data" "$S/data"
printf '[preset.0]\n\nname="Windows Desktop"\nplatform="Windows Desktop"\nrunnable=true\nexport_path=""\n\n[preset.0.options]\n\nbinary_format/embed_pck=false\nbinary_format/architecture="x86_64"\n' > "$S/game/export_presets.cfg"
mkdir -p "$S/_out"
"$G" --headless --path "$(winpath "$S/game")" --import > "$S/import.log" 2>&1 || true
"$G" --headless --path "$(winpath "$S/game")" --export-debug "Windows Desktop" "$(winpath "$S/_out/REALM_M2.exe")" > "$S/export.log" 2>&1
cp -r "$REPO/data" "$S/_out/data"
cp "$REPO/game/realm_voxel.gdextension" "$S/_out/realm_voxel.gdextension"
cp "$REPO/docs/M2_PLAYTEST.md" "$S/_out/M2_PLAYTEST.md"
for req in REALM_M2.exe REALM_M2.pck realm_voxel.windows.template_debug.x86_64.dll realm_voxel.gdextension M2_PLAYTEST.md; do
  [ -f "$S/_out/$req" ] || { echo "EXPORT FAILED: missing $req in $S/_out (see $S/export.log)"; exit 1; }
done
[ -d "$S/_out/data" ] || { echo "EXPORT FAILED: missing data/ in $S/_out"; exit 1; }
"$PY" - "$(pypath "$S")" <<'PY'
import os, sys, zipfile
s = sys.argv[1]
out = os.path.join(s, "_out")
zpath = os.path.join(s, "REALM_M2.zip")
with zipfile.ZipFile(zpath, "w", zipfile.ZIP_DEFLATED) as z:
    for d, _, files in os.walk(out):
        for f in files:
            p = os.path.join(d, f)
            z.write(p, os.path.join("REALM_M2", os.path.relpath(p, out)))
print("zip", os.path.getsize(zpath), "bytes")
PY
echo "STAGED $S/_out ($(ls "$S/_out" | tr '\n' ' '))"
if [ "$2" = "check" ]; then
  U="$S/unzip check"
  rm -rf "$U"; mkdir -p "$U"
  "$PY" -c "import zipfile,sys; zipfile.ZipFile(sys.argv[1]).extractall(sys.argv[2])" "$(pypath "$S/REALM_M2.zip")" "$(pypath "$U")"
  rc=0
  ( cd "$U/REALM_M2" && ./REALM_M2.exe --headless --fixed-fps 60 -- --test-sweep minutes=1 seed=4242 ) > "$S/unzip_check.log" 2>&1 || rc=$?
  grep -E "INN FALL SWEEP: (PASS|FAIL)" "$S/unzip_check.log" || true
  echo "UNZIP CHECK exit $rc (from $U/REALM_M2)"
  [ "$rc" -ne 0 ] && exit "$rc"
  # Missing-data fail-fast gate: deleting data/ beside the exe must print a clear error and exit non-zero promptly
  # with zero SCRIPT ERROR lines (never hang in a Nil-reference loop).
  U_ND="$S/no data check"
  rm -rf "$U_ND"; mkdir -p "$U_ND"
  cp -r "$U/REALM_M2" "$U_ND/REALM_M2"
  rm -rf "$U_ND/REALM_M2/data"
  "$PY" - "$(pypath "$U_ND/REALM_M2/REALM_M2.exe")" "$(pypath "$S/no_data_check.log")" <<'PY'
import os, subprocess, sys
exe, logp = sys.argv[1], sys.argv[2]
try:
    p = subprocess.run(
        [exe, "--headless", "--fixed-fps", "60", "--", "--test-sweep", "minutes=1", "seed=777"],
        cwd=os.path.dirname(exe), stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True, timeout=20
    )
    out = p.stdout or ""
    rc = p.returncode
except subprocess.TimeoutExpired as e:
    out = (e.stdout.decode("utf-8", "replace") if isinstance(e.stdout, bytes) else (e.stdout or ""))
    rc = 124
open(logp, "w", encoding="utf-8").write(out)
has_msg = "no data folder beside the game" in out
script_errs = out.count("SCRIPT ERROR")
ok = (rc == 2) and has_msg and (script_errs == 0)
print(f"NO-DATA FAIL-FAST {'PASS' if ok else 'FAIL'}: exit={rc} msg={has_msg} script_errors={script_errs}")
sys.exit(0 if ok else 1)
PY
  exit $?
fi
