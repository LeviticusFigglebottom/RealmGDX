#!/bin/bash
# A ruler who sees to one of his towns himself (SIM_CONTRACT 20.29). Builds and runs tests/own_works_test.cpp.
#   bash tests/own_works.sh           the test
#   bash tests/own_works.sh --plant   planted fault: the order never reaches the history; must FAIL
cd "$(dirname "$0")/.."
make -s -j"${JOBS:-2}" own_works_test >/dev/null || { echo "own_works: build FAILED"; exit 1; }
./build/linux/own_works_test "$@"
