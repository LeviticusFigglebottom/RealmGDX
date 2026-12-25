#!/bin/bash
# Build the native VoxelWorld tests for Windows from WSL (hymn): wsl -d hymn -- bash build_tests.sh
set -e
D="$(cd "$(dirname "$0")" && pwd)"
x86_64-w64-mingw32-g++ -O2 -std=c++17 -Wall -Wno-unused-variable -static -o "$D/vw_tests.exe" "$D/vw_tests.cpp" "$D/../src/world/vw_core.cpp" -lpsapi
echo built "$D/vw_tests.exe"
