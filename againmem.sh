#!/bin/bash
# againmem.sh <suite> [mem]: a suite of the sweep killed by the full memory runs again, the void log put by
cd /home/user/w; R=0101_idle_sk-after-sweep_gt3; n=$1; mv res/$R/$n.log res/$R/$n.json res_void/ 2>/dev/null
python3 add.py 0490 $R /home/user/w/nab "$n@${2:-6.0}#again"
