#!/bin/bash
# Player directives (P5 leader verbs): builds and runs tests/directives_test.cpp (validation, effects vs a twin,
# lapse, save/load and delta with an active directive, hash neutrality of a world without directives).
cd "$(dirname "$0")/.."
make -s -j"${JOBS:-2}" directives_test >/dev/null || { echo "directives: build FAILED"; exit 1; }
./build/linux/directives_test
