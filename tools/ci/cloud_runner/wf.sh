#!/bin/bash
# stands for good: ends test_weapon_fit (which never exits on Linux) twenty seconds after its verdict, by the run in progress
while :; do sleep 6; for r in /home/user/gt7/jobs/*weapon_fit*.run; do [ -e "$r" ] || continue; id=$(grep -oP '"id": "\K[^"]+' "$r"); grep -qE 'WEAPON FIT: [0-9]+ checks' "/home/user/gt7/logs/$id.log" 2>/dev/null && { sleep 20; pkill -TERM -f '^timeout --kill-after=15 [0-9]+ .*test_weapon_fit.gd'; sleep 20; }; done; done
