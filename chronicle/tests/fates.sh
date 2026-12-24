#!/bin/bash
# A fallen ruler, a lost realm and a plague are remembered (living politics): bash tests/fates.sh [--plant 1|2]
cd "$(dirname "$0")/.."
set -e
make -s -j2 build/linux/chronicle_cli
g++ -std=c++20 -O2 -Wall -Wextra -Wno-missing-field-initializers -Isrc -Itheme tests/fates_test.cpp build/linux/src/*.o build/linux/theme/*.o -o build/linux/fates_test -pthread
gunzip -c tests/saves/pre_names_free_cities_y6.sav.gz > build/linux/fates_old.sav
./build/linux/fates_test "$@"
