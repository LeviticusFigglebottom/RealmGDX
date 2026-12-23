#!/bin/bash
# World points of interest and dungeon sites (RECORDS.md section 4, chronicle/src/world_sites.cpp): builds and runs
# tests/world_sites_test.cpp from chronicle/ (the test also finds data/ from the repository root, or CHRONICLE_DATA).
# Read-only view (state hash untouched), determinism, zero non-shipwreck sites on water, every world has a dungeon
# (v2 across 5 landmasses x 6 presets), and two planted faults the counters must catch. Exit non-zero on any failure.
cd "$(dirname "$0")/.."
make -s -j"${JOBS:-2}" world_sites_test >/dev/null || { echo "world_sites: build FAILED"; exit 1; }
./build/linux/world_sites_test
