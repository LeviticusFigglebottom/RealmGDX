#!/bin/bash
# the lines the dungeons lane asked for, uncut, from the seeds that have ended
cd /home/user/w/res/1230_141757_dungeons_gt3
{ echo "**GT3 has test_barrow_road seeds 14 and 15.** Seeds 11, 12, 13 and the preset_check runs are not mine. BOT_ROW and PASS/FAIL lines whole:"; echo
for s in 14 15; do f=barrow_road_seed$s; [ -f $f.json ] || continue; echo "Seed $s on b7c48b20f0 (exit $(grep -o '"rc": [0-9-]*' $f.json | cut -d' ' -f2)):"; echo '```'; grep -E 'BOT_ROW|^\s*(\[?(PASS|FAIL)|ok )|SUMMARY|SCRIPT ERROR' $f.log; echo '```'; echo; done; } > NOTE.md
