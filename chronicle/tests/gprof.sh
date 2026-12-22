#!/bin/bash
cd "$(dirname "$0")/.."
mkdir -p /tmp/gp && cd /tmp/gp
g++ -std=c++20 -O2 -pg -I/mnt/c/Users/${USERNAME:-$USER}/Documents/GitHub/RealmGDX/chronicle/src -I/mnt/c/Users/${USERNAME:-$USER}/Documents/GitHub/RealmGDX/chronicle/theme /mnt/c/Users/${USERNAME:-$USER}/Documents/GitHub/RealmGDX/chronicle/src/*.cpp /mnt/c/Users/${USERNAME:-$USER}/Documents/GitHub/RealmGDX/chronicle/theme/*.cpp /mnt/c/Users/${USERNAME:-$USER}/Documents/GitHub/RealmGDX/chronicle/cli/chronicle_cli.cpp -o cli_pg -pthread
cd /mnt/c/Users/${USERNAME:-$USER}/Documents/GitHub/RealmGDX/chronicle
/tmp/gp/cli_pg --preset ../data/config/presets/old_empire.json --seed 1 --years 20 --quiet --threads 1 --set world.size=custom --set world.size_km=12.65 2>&1 | grep perf
mv gmon.out /tmp/gp/
gprof -b -p /tmp/gp/cli_pg /tmp/gp/gmon.out | head -25
