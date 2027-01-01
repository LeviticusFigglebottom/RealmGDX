#!/bin/bash
# A player at a town that has risen for bread (SIM_CONTRACT 20.28). Builds and runs tests/riot_play_test.cpp.
#   bash tests/riot_play.sh           the test
#   bash tests/riot_play.sh --plant   planted fault: what he does never reaches the history; must FAIL
cd "$(dirname "$0")/.."
make -s -j"${JOBS:-2}" riot_play_test >/dev/null || { echo "riot_play: build FAILED"; exit 1; }
./build/linux/riot_play_test "$@"
