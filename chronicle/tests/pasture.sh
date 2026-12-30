#!/bin/bash
# Pasture and fishing water for later generations (worldgen.cpp, economy.model=living). Builds and runs tests/pasture_test.cpp.
#   bash tests/pasture.sh           the test
#   bash tests/pasture.sh --plant   planted fault: the pastures as the first herders alone would have them; must FAIL
cd "$(dirname "$0")/.."
make -s -j"${JOBS:-2}" pasture_test >/dev/null || { echo "pasture: build FAILED"; exit 1; }
./build/linux/pasture_test "$@"
