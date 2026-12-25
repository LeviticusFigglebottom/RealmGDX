#!/bin/bash
# Live caravan hazards (SIM_CONTRACT §20.11): builds and runs tests/caravan_delay_test.cpp (no player = no change,
# weather / war / road delays and road raids with a player, threads, save/load and delta, leave stops them).
cd "$(dirname "$0")/.."
make -s -j"${JOBS:-2}" caravan_delay_test >/dev/null || { echo "caravan_delay: build FAILED"; exit 1; }
./build/linux/caravan_delay_test
