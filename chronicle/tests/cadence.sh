#!/bin/bash
# Live politics cadence (SIM_CONTRACT §20.9): builds and runs tests/cadence_test.cpp (defaults hash-neutral,
# history before join unchanged, wars/peace near the player within days with the live set, army speed, save/load).
cd "$(dirname "$0")/.."
make -s -j"${JOBS:-2}" cadence_test >/dev/null || { echo "cadence: build FAILED"; exit 1; }
./build/linux/cadence_test
