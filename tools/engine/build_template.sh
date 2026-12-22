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
# Three ready-made libraries, the ones the official build takes (godot-build-scripts/build.sh), checked against the SHA-256 GitHub
# publishes for each. ANGLE is the "gcc-13" package: Godot's own install_angle.py fetches the plain "gcc" one, which does not link here.
# And it is release 7578, not the 8118.1 the scripts name: the official 4.8 beta 5 file carries 7578's own mark (git hash aaebda1c5a40).
D=bin/build_deps; G=https://github.com/godotengine; mkdir -p "$D" "$W/zip"
ready() {   # <file name> <address> <sha256> <folder to unpack in>
  [ -f "$W/zip/$1" ] || curl -sfL -o "$W/zip/$1" "$2"
  echo "$3  $W/zip/$1" | sha256sum -c -
  python3 -c "import shutil, sys; shutil.unpack_archive(sys.argv[1], sys.argv[2])" "$W/zip/$1" "$4"
}
ready angle_7578.zip $G/godot-angle-static/releases/download/chromium/7578/godot-angle-static-x86_64-gcc-13-release.zip \
  8b70c38be4120ba73d8f926b1b62929d9c59aebbb389197913ba69939e4815a1 $D/angle-x86_64-gcc
ready mesa.zip $G/godot-nir-static/releases/download/25.3.1-3/godot-nir-static-x86_64-gcc-release.zip \
  dc98a962ac90613a4fccf29082d34b12fcb97bf3819517125bc3d1c86ed31afc $D/mesa-x86_64-gcc
ready accesskit.zip $G/godot-accesskit-c-static/releases/download/0.23.1/accesskit-c-0.23.1.zip \
  b9b42ccf2443c880afdb69057347c0d359e10865e29c35bff92ef7a4981ec3f7 "$W/zip/accesskit"
[ -d $D/accesskit ] || cp -r "$W/zip/accesskit"/accesskit-c-* $D/accesskit
diff -rq -x version "$W/zip/accesskit"/accesskit-c-* $D/accesskit || { echo "AccessKit in $D is not the checked one"; exit 1; }
# Two things SCons looks for by name, given to this build alone (the machine's own settings are not touched): a MinGW with posix
# threads under the plain names, and a pkg-config that says no where there is none (only the Linux platform asks, to say it cannot).
T="$W/tools"; mkdir -p "$T"
for t in gcc g++ cpp gcc-ar gcc-nm gcc-ranlib; do
  P=$(command -v x86_64-w64-mingw32-$t-posix) && ln -sf "$P" "$T/x86_64-w64-mingw32-$t"
done
command -v pkg-config > /dev/null || { printf '#!/bin/sh\nexit 1\n' > "$T/pkg-config"; chmod +x "$T/pkg-config"; }
export PYTHONPATH="$W/python"                          # one Python module its scripts want, in a folder of this build
python3 -c 'import zstandard' 2>/dev/null || python3 -m pip install -q --target "$W/python" zstandard==0.25.0
export PATH="$T:/usr/local/bin:/usr/bin:/bin:/usr/sbin"       # under WSL the Windows folders stay out
# The options of godot-build-scripts/build-windows/build.sh for x86_64, but for the debug symbols (kept in a file of their own there).
OPTS="platform=windows arch=x86_64 target=template_release production=yes use_mingw=yes d3d12=yes"
# PROOF=1: without ANGLE, for a MinGW too old to link Godot's ready-made one (Ubuntu's GCC 13). To test the patch with; not to be shipped.
[ -z "${PROOF:-}" ] || OPTS="$OPTS angle=no"
export GODOT_VERSION_STATUS=beta5          # set by the official script too, not in the source: our caches have the version text in their key
export BUILD_NAME=official                 # GDExtensions and saves read the version text: it stays that of the official build
[ -z "${DRY:-}" ] || { scons -n -j2 warnings=no $OPTS 2>&1 | head -12 || true; exit 0; }      # DRY=1: does it get as far as compiling?
# scons does not see a changed library of the system or of the zips: always link.
rm -f bin/godot.windows.template_release.x86_64.exe bin/godot.windows.template_release.x86_64.console.exe
scons -j"$JOBS" warnings=no progress=no $OPTS 2>&1 | tee "$W/build.log" | grep -vE "^(Compiling|Generating)" || true
E=bin/godot.windows.template_release.x86_64.exe
[ -f $E ] && ! grep -q "building terminated because of errors" "$W/build.log" || { tail -30 "$W/build.log"; exit 1; }
cp $E "$OUT/windows_release_x86_64.exe"
sha256sum "$OUT/windows_release_x86_64.exe" | cut -d' ' -f1 > "$OUT/windows_release_x86_64.exe.sha256"
{ echo "godot $SHA + gdscript_operator_race.patch ($(sha256sum "$HERE/gdscript_operator_race.patch" | cut -d' ' -f1))"
  echo "options: $OPTS"; x86_64-w64-mingw32-gcc --version | head -1; scons --version | sed -n 2p; } > "$OUT/build.txt"
cat "$OUT/build.txt" "$OUT/windows_release_x86_64.exe.sha256"; ls -la "$OUT"
