#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
make -s -j8 world_sites_test
./build/linux/world_sites_test
