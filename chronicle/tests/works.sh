#!/bin/bash
# The crown's works (SIM_CONTRACT 20.26): the month's wages have a name while a player is there. Builds and runs tests/works_test.cpp.
#   bash tests/works.sh           the test
#   bash tests/works.sh --plant    planted fault: every work is called a roof; must FAIL
cd "$(dirname "$0")/.."
make -s -j"${JOBS:-2}" works_test >/dev/null || { echo "works: build FAILED"; exit 1; }
./build/linux/works_test "$@"
