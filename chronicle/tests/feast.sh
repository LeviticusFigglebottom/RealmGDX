#!/bin/bash
# The harvest feast, and no famine without an end (living economy): bash tests/feast.sh [--plant 1|2]
cd "$(dirname "$0")/.."
set -e
make -s -j2 build/linux/chronicle_cli
g++ -std=c++20 -O2 -Wall -Wextra -Wno-missing-field-initializers -Isrc -Itheme tests/feast_test.cpp build/linux/src/*.o build/linux/theme/*.o -o build/linux/feast_test -pthread
./build/linux/feast_test "$@"
