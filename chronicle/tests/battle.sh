#!/bin/bash
# The instanced battle (GAME_PLAN §4.5, OP_P_BATTLE): builds and runs tests/battle_test.cpp (the hold, the close's
# numbers, save/load with a held pair, release without a draw).
cd "$(dirname "$0")/.."
make -s -j"${JOBS:-2}" battle_test >/dev/null || { echo "battle: build FAILED"; exit 1; }
./build/linux/battle_test
