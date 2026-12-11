#!/bin/bash
# Build the native M3 streaming tests for Windows from WSL (hymn): wsl -d hymn -- bash build_stream_tests.sh
set -e
D="$(cd "$(dirname "$0")" && pwd)"
x86_64-w64-mingw32-g++ -O2 -std=c++17 -Wall -Wno-unused-variable -static -o "$D/stream_tests.exe" "$D/stream_tests.cpp" "$D/../src/stream/sm_core.cpp" "$D/../src/world/vw_core.cpp" -lpsapi
echo built "$D/stream_tests.exe"
