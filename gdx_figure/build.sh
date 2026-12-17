#!/bin/bash
# Builds realm_figure (the figure sculptor) into game/bin. Run inside WSL: bash gdx_figure/build.sh [platform] [target...]
# The build folder is private (~/realm_figure); godot-cpp is copied into it, so no other build is touched.
set -e
P=${1:-windows}; shift || true
T=${*:-"template_debug template_release"}
SRC="$(cd "$(dirname "$0")" && pwd)"
CPP=${GODOT_CPP:-~/realm/godot-cpp}
W=~/realm_figure
mkdir -p $W/out
[ -d $W/godot-cpp ] || cp -r $CPP $W/godot-cpp
rsync -a --delete "$SRC/src/" $W/src/
cp "$SRC/SConstruct" "$SRC/../gdx/extension_api.json" $W/
cd $W
set -o pipefail
for t in $T; do
  EXTRA=""; [ "$P" = windows ] && EXTRA="use_mingw=yes"
  scons -j${JOBS:-6} platform=$P $EXTRA target=$t custom_api_file=extension_api.json 2>&1 | tail -15
done
if [ "$P" = windows ]; then x86_64-w64-mingw32-strip out/*.dll; fi
# Only the libraries of this run's platform and targets. A copy that fails (Godot has the file open) must be seen.
EXT=so; [ "$P" = windows ] && EXT=dll
for t in $T; do
  cp -f "out/realm_figure.$P.$t.x86_64.$EXT" "$SRC/../game/bin/" || { echo "error: could not replace game/bin/realm_figure.$P.$t (in use?)"; exit 1; }
done
ls -la "$SRC/../game/bin/" | grep realm_figure
