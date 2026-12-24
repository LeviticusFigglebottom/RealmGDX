#!/bin/bash
# Relief (SIM_CONTRACT 20.21): a ruler sends grain to a town whose granary burnt. Builds and runs tests/relief_test.cpp.
#   bash tests/relief.sh           the test
#   bash tests/relief.sh --plant   planted fault: the relief is held off by hand; must FAIL
cd "$(dirname "$0")/.."
make -s -j"${JOBS:-2}" relief_test >/dev/null || { echo "relief: build FAILED"; exit 1; }
./build/linux/relief_test "$@"
