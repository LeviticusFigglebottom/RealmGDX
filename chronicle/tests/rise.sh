#!/bin/bash
# Roads up for a small realm (politics.model=living, sys_politics.cpp "Roads up"): builds and runs tests/rise_test.cpp
# (the gate, leagues, a conquest's momentum, a breakaway's, claims by marriage and unions, an able ruler, rich towns'
# hired swords, and leagues in a living world, each with its cause in why()).
cd "$(dirname "$0")/.."
make -s -j"${JOBS:-2}" rise_test >/dev/null || { echo "rise: build FAILED"; exit 1; }
./build/linux/rise_test
