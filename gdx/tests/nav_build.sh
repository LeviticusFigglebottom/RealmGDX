#!/bin/bash
# Isolated build for Track NAV:
# - Compiles realm_voxel.windows.template_debug.x86_64.dll in ~/nav_build (-j4 max)
#   and copies ONLY into spikes/nav/bin/ (never touches game_bin/).
# - Optionally compiles gdx/tests/nav_tests (Linux) and gdx/tests/nav_tests.exe (MinGW).
set -euo pipefail

MODE="${1:-dll}"
TESTS_DIR="$(cd "$(dirname "$0")" && pwd)"
GDX_DIR="$(cd "$TESTS_DIR/.." && pwd)"
REPO_DIR="$(cd "$GDX_DIR/.." && pwd)"

build_dll() {
    local W="$HOME/nav_build/gdx"
    mkdir -p "$W" "$HOME/nav_build/game_bin"
    if [ ! -d "$HOME/nav_build/godot-cpp" ]; then
        cp -a "$HOME/realm/godot-cpp" "$HOME/nav_build/godot-cpp"
    fi
    rsync -a --delete "$GDX_DIR/src/" "$W/src/"
    cp "$GDX_DIR/SConstruct" "$GDX_DIR/extension_api.json" "$W/"
    ln -sfn "$HOME/nav_build/godot-cpp" "$W/godot-cpp"
    cd "$W"
    scons -j4 platform=windows use_mingw=yes target=template_debug custom_api_file=extension_api.json
    mkdir -p "$REPO_DIR/spikes/nav/bin"
    cp -f "$HOME/nav_build/game_bin/realm_voxel.windows.template_debug.x86_64.dll" \
          "$REPO_DIR/spikes/nav/bin/realm_voxel.windows.template_debug.x86_64.dll"
    ls -la "$REPO_DIR/spikes/nav/bin/realm_voxel.windows.template_debug.x86_64.dll"
}

build_tests() {
    local SRC="$TESTS_DIR/nav_tests.cpp"
    local CORE="$GDX_DIR/src/nav/nav_core.cpp"
    local VW="$GDX_DIR/src/world/vw_core.cpp"
    g++ -O2 -std=c++17 -Wall -Wextra -Werror -pthread \
        -I"$GDX_DIR/src" -o "$TESTS_DIR/nav_tests" "$SRC" "$CORE" "$VW"
    x86_64-w64-mingw32-g++ -O2 -std=c++17 -Wall -Wextra -Werror -Wno-cast-function-type -static -pthread \
        -I"$GDX_DIR/src" -o "$TESTS_DIR/nav_tests.exe" "$SRC" "$CORE" "$VW" -lpsapi
    ls -la "$TESTS_DIR/nav_tests" "$TESTS_DIR/nav_tests.exe"
}

run_regress() {
    local R="$HOME/nav_build/reg"
    mkdir -p "$R"
    x86_64-w64-mingw32-g++ -O2 -std=c++17 -Wall -Wno-unused-variable -static \
        -o "$R/vw_tests.exe" "$TESTS_DIR/vw_tests.cpp" "$GDX_DIR/src/world/vw_core.cpp" -lpsapi
    x86_64-w64-mingw32-g++ -O2 -std=c++17 -Wall -Wno-unused-variable -static \
        -o "$R/stream_tests.exe" "$TESTS_DIR/stream_tests.cpp" "$GDX_DIR/src/stream/sm_core.cpp" "$GDX_DIR/src/world/vw_core.cpp" -lpsapi
    g++ -O2 -std=c++17 -Wall -Wno-unused-variable -pthread \
        -o "$R/vw_tests" "$TESTS_DIR/vw_tests.cpp" "$GDX_DIR/src/world/vw_core.cpp"
    g++ -O2 -std=c++17 -Wall -Wno-unused-variable -pthread \
        -o "$R/stream_tests" "$TESTS_DIR/stream_tests.cpp" "$GDX_DIR/src/stream/sm_core.cpp" "$GDX_DIR/src/world/vw_core.cpp"
    echo "=== VW_TESTS (Linux) ==="
    "$R/vw_tests"
    echo "=== STREAM_TESTS (Linux) ==="
    "$R/stream_tests"
}

case "$MODE" in
    dll)     build_dll ;;
    tests)   build_tests ;;
    all)     build_dll; build_tests ;;
    regress) run_regress ;;
    *)       echo "Usage: $0 [dll|tests|all|regress]"; exit 2 ;;
esac
