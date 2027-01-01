#!/usr/bin/env bash
# The common man who carries his ruler's answer to an envoy (cloud W): builds and runs tests/bear_test.cpp.
set -u
cd "$(dirname "$0")/.."
make -s -j"${JOBS:-2}" bear_test >/dev/null || { echo "bear: build FAILED"; exit 1; }
./build/linux/bear_test
