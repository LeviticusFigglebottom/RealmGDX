#!/bin/bash
# Succession by claim (OP_P_CROWN, SIM_CONTRACT §20.13): builds and runs tests/crown_test.cpp (validation and its
# reasons, the named claimant crowned with the usual marks, killed-then-crowned holds against the realm's own
# succession, save/load + delta, a planted fault under the rule check).
cd "$(dirname "$0")/.."
make -s -j"${JOBS:-2}" crown_test >/dev/null || { echo "crown: build FAILED"; exit 1; }
./build/linux/crown_test || exit 1
echo "crown: ok"
