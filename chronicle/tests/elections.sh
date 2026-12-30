#!/bin/bash
# The seat of a council or a free city, voted on once a year (§20.24): bash tests/elections.sh [--plant]
cd "$(dirname "$0")/.."
set -e
make -s -j2 build/linux/chronicle_cli
g++ -std=c++20 -O2 -Wall -Wextra -Wno-missing-field-initializers -Isrc -Itheme tests/elections_test.cpp build/linux/src/*.o build/linux/theme/*.o -o build/linux/elections_test -pthread
./build/linux/elections_test "$@"
