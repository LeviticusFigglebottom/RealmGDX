#!/bin/bash
# Build the Chronicle GDExtension DLL (Windows, MinGW) from WSL hymn:
#   wsl -d hymn -- bash /mnt/c/Users/<user>/Documents/GitHub/RealmGDX/chronicle/gdx/build.sh [template_debug|template_release]
# Uses a private workdir ~/realm/chronicle_gdx with its own copy of ~/realm/godot-cpp (copied once),
# so the realm_voxel build (gdx/) is never touched. Output: chronicle/build/gdx/ and
# spikes/chronicle_view/bin/.
set -e
T=${1:-template_debug}
GDX="$(cd "$(dirname "$0")" && pwd)"
CH="$(cd "$GDX/.." && pwd)"
ROOT="$(cd "$CH/.." && pwd)"
W=~/realm/chronicle_gdx
mkdir -p $W/src $W/chronicle_src $W/theme
if [ ! -d $W/godot-cpp ]; then echo "copying godot-cpp (once)"; cp -a ~/realm/godot-cpp $W/godot-cpp; fi
rsync -a --delete "$GDX/src/" $W/src/
rsync -a --delete --include='*.h' --include='*.cpp' --exclude='*' "$CH/src/" $W/chronicle_src/
rsync -a --delete "$CH/theme/" $W/theme/
sed "s#../src/##" "$CH/cli/pool.h" > $W/chronicle_src/pool.h
cp "$GDX/SConstruct" $W/
[ -f $W/extension_api.json ] || cp "$ROOT/gdx/extension_api.json" $W/
JOBS=${JOBS:-4}
cd $W && scons -j"$JOBS" platform=windows use_mingw=yes target=$T custom_api_file=extension_api.json 2>&1 | grep -E 'error|warning: unused|Error|done|up to date' | tail -20
mkdir -p "$CH/build/gdx"
cp -f $W/out/chronicle.windows.$T.x86_64.dll "$CH/build/gdx/"
# NO_SPIKE_COPY=1: leave spikes/chronicle_view/bin alone (another workflow may own spikes/ while this runs).
if [ -z "$NO_SPIKE_COPY" ]; then
  mkdir -p "$ROOT/spikes/chronicle_view/bin"
  cp -f $W/out/chronicle.windows.$T.x86_64.dll "$ROOT/spikes/chronicle_view/bin/"
fi
ls -la "$CH/build/gdx/"
