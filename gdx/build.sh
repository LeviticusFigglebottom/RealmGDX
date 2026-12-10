#!/bin/bash
# Build realm_voxel for Windows from WSL (hymn distro). Usage: wsl -d hymn -- bash build.sh [target]
set -e
T=${1:-template_debug}
SRC="$(cd "$(dirname "$0")" && pwd)"
W=~/realm/gdx
mkdir -p $W && rsync -a --delete "$SRC/src/" $W/src/ && cp "$SRC/SConstruct" "$SRC/extension_api.json" $W/
ln -sfn ~/realm/godot-cpp $W/godot-cpp
cd $W && scons -j8 platform=windows use_mingw=yes target=$T custom_api_file=extension_api.json 2>&1 | tail -4
mkdir -p "$SRC/../game_bin" && cp -f $W/../game_bin/realm_voxel.windows.$T.x86_64.dll "$SRC/../game_bin/"
ls -la "$SRC/../game_bin/"
