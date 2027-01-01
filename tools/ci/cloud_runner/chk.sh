#!/bin/bash
# chk.sh TREE res://path.gd : does it parse? Waits until the running games leave 9 GB, or says so after a minute and a half
for i in $(seq 9); do [ $(awk '/MemAvailable/{print int($2/1024)}' /proc/meminfo) -gt 9000 ] && { timeout 80 /home/user/.cache/realmgdx-cloud/godot/godot --headless --path /home/user/w/$1/game --check-only --script $2 2>&1 | grep -iE "error" | head -5; echo checked; exit; }; sleep 10; done; echo "no room, not checked"
