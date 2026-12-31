#!/bin/bash
# A hungry town rises (SIM_CONTRACT 20.27). Builds and runs tests/riot_test.cpp.
#   bash tests/riot.sh                the test
#   bash tests/riot.sh --plant 1|2    planted faults: no ground, no end; must FAIL
cd "$(dirname "$0")/.."
make -s -j"${JOBS:-2}" riot_test >/dev/null || { echo "riot: build FAILED"; exit 1; }
./build/linux/riot_test "$@"
