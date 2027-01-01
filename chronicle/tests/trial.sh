#!/bin/bash
# Whoever spoke for a risen town before the bench (SIM_CONTRACT 20.30). Builds and runs tests/trial_test.cpp.
#   bash tests/trial.sh           the test
#   bash tests/trial.sh --plant   planted fault: what the bench says is struck out; must FAIL
cd "$(dirname "$0")/.."
make -s -j"${JOBS:-2}" trial_test >/dev/null || { echo "trial: build FAILED"; exit 1; }
./build/linux/trial_test "$@"
