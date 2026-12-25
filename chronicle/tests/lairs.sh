#!/bin/bash
# Lairs as living things and the guard against a standstill (src/lairs.cpp): builds and runs tests/lairs_test.cpp.
#   bash tests/lairs.sh           the test
#   bash tests/lairs.sh --plant   planted faults: the den he cleared is another town's, and the guard is switched off; must FAIL
cd "$(dirname "$0")/.."
make -s -j"${JOBS:-2}" lairs_test >/dev/null || { echo "lairs: build FAILED"; exit 1; }
./build/linux/lairs_test "$@"
