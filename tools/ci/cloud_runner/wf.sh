#!/bin/bash
# ends test_weapon_fit (mine) half a minute after its verdict is printed
for i in $(seq 900); do sleep 5; l=$(ls /home/user/gt7/logs/*weapon_fit.log 2>/dev/null | tail -1); [ -n "$l" ] && grep -qE 'WEAPON FIT: [0-9]+ checks' "$l" && { sleep 20; pkill -TERM -f '^timeout --kill-after=15 [0-9]+ .*test_weapon_fit.gd'; exit; }; done
