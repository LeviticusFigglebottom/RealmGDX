#!/usr/bin/env bash
# An heir takes up the road (cloud U): builds and runs tests/succeed_test.cpp.
set -u
cd "$(dirname "$0")/.."
make -s -j"${JOBS:-2}" succeed_test >/dev/null || { echo "succeed: build FAILED"; exit 1; }
./build/linux/succeed_test
