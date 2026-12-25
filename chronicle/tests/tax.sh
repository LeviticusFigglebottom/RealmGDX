#!/bin/bash
# Tax at the collector (SIM_CONTRACT §20.10, OP_P_TAX): builds and runs tests/tax_test.cpp (treasury in coin,
# a refusal's unrest and standing, rejections, staged knobs neutral, save/load and delta).
cd "$(dirname "$0")/.."
make -s -j"${JOBS:-2}" tax_test >/dev/null || { echo "tax: build FAILED"; exit 1; }
./build/linux/tax_test
