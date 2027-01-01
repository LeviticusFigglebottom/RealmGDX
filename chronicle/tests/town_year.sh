#!/bin/bash
# A player's town, its year day by day (YEAR_TO_DAYS.md): bash tests/town_year.sh [--plant 1|2]
# Without an argument also both plants, each of which must fail.
cd "$(dirname "$0")/.."
set -e
make -s -j2 build/linux/chronicle_cli
g++ -std=c++20 -O2 -Wall -Wextra -Wno-missing-field-initializers -Isrc -Itheme tests/town_year_test.cpp build/linux/src/*.o build/linux/theme/*.o -o build/linux/town_year_test -pthread
./build/linux/town_year_test "$@"
[ $# -gt 0 ] && exit 0
! ./build/linux/town_year_test --plant 1 | grep -q "PASS Y1" || { echo "FAIL plant 1 not caught"; exit 1; }
! ./build/linux/town_year_test --plant 2 | grep -q "PASS Y2" || { echo "FAIL plant 2 not caught"; exit 1; }
echo "both plants caught"
