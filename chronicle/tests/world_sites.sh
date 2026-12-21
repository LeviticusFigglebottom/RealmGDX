#!/bin/bash
# Read-only world sites and positioned events (RECORDS.md section 4): builds and runs tests/world_sites_test.cpp.
# This file was emptied by 44465a7c (2026-12-18), so it ran nothing and exited 0; restored by cloud T.
cd "$(dirname "$0")/.."
make -s -j"${JOBS:-2}" world_sites_test >/dev/null || { echo "world_sites: build FAILED"; exit 1; }
./build/linux/world_sites_test
