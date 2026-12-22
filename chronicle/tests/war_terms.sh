#!/usr/bin/env bash
# A ruler's war (cloud U): builds and runs tests/war_terms_test.cpp (both hosts, dawn hold, meeting, upkeep,
# the feed rule, terms by score, save/load in mid-war).
set -u
cd "$(dirname "$0")/.."
make -s -j"${JOBS:-2}" war_terms_test >/dev/null || { echo "war_terms: build FAILED"; exit 1; }
./build/linux/war_terms_test
