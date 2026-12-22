#!/bin/bash
# The Windows release template of Godot a661dfdbc with gdscript_operator_race.patch, built in Linux (here: WSL).
#   bash tools/engine/build_template.sh <work folder> <out folder> [jobs=8]
# Needs: git, python3, scons 4+, mingw-w64 GCC with posix threads (Ubuntu: scons g++-mingw-w64-x86-64-posix), about 12 GB of disk,
# 10 GB of memory for the last link. Downloads: Godot's source, and from the same project its static Mesa NIR, ANGLE and
# AccessKit (the versions its own scripts at this commit name). Not Microsoft's Agility SDK or PIX: the official build leaves
# them out too. The template goes to <out folder>, with its SHA-256 and build.txt beside it. Nothing of it is committed.
set -euo pipefail
SHA=a661dfdbccc664ccca57ad76c2bb5dcd8f3fc768
W=$1; OUT=$2; JOBS=${3:-8}
HERE="$(cd "$(dirname "$0")" && pwd)"
mkdir -p "$W" "$OUT"
[ -d "$W/src/.git" ] || git init -q "$W/src"
cd "$W/src"
git remote add origin https://github.com/godotengine/godot.git 2>/dev/null || true
git cat-file -e $SHA 2>/dev/null || git fetch -q --depth 1 origin $SHA
git checkout -q --force --detach $SHA
[ "$(git rev-parse HEAD)" = $SHA ] || { echo "not the source of our Godot"; exit 1; }
git apply "$HERE/gdscript_operator_race.patch"
[ "$(git diff --name-only)" = modules/gdscript/gdscript_vm.cpp ] || { echo "more than the patch is changed"; exit 1; }
D=bin/build_deps
if [ ! -d $D/mesa-x86_64-gcc ]; then
  MESA=$(sed -n 's/^mesa_version = "\(.*\)"/\1/p' misc/scripts/install_d3d12_sdk_windows.py)
  mkdir -p $D && curl -sfL -o $D/mesa.zip "https://github.com/godotengine/godot-nir-static/releases/download/$MESA/godot-nir-static-x86_64-gcc-release.zip"
  python3 -c "import shutil; shutil.unpack_archive('$D/mesa.zip', '$D/mesa-x86_64-gcc')"
fi
[ -d $D/angle-x86_64-gcc ] || env -u LOCALAPPDATA python3 misc/scripts/install_angle.py
[ -d $D/accesskit ] || env -u LOCALAPPDATA python3 misc/scripts/install_accesskit.py
# The options of godot-build-scripts/build-windows/build.sh for x86_64, but for the debug symbols (kept in a file of their own there).
OPTS="platform=windows arch=x86_64 target=template_release production=yes use_mingw=yes d3d12=yes"
export BUILD_NAME=official                 # GDExtensions and saves read the version text: it stays that of the official build
scons -j"$JOBS" warnings=no progress=no $OPTS 2>&1 | tee "$W/build.log" | grep -vE "^(Compiling|Generating)" || true
E=bin/godot.windows.template_release.x86_64.exe
[ -f $E ] || { tail -30 "$W/build.log"; exit 1; }
cp $E "$OUT/windows_release_x86_64.exe"
sha256sum "$OUT/windows_release_x86_64.exe" | cut -d' ' -f1 > "$OUT/windows_release_x86_64.exe.sha256"
{ echo "godot $SHA + gdscript_operator_race.patch ($(sha256sum "$HERE/gdscript_operator_race.patch" | cut -d' ' -f1))"
  echo "options: $OPTS"; x86_64-w64-mingw32-gcc-posix --version | head -1; scons --version | sed -n 2p; } > "$OUT/build.txt"
cat "$OUT/build.txt" "$OUT/windows_release_x86_64.exe.sha256"; ls -la "$OUT"
