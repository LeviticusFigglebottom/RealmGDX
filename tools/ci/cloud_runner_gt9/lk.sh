#!/bin/bash
cut -c1-500 $1; cd /home/user/gt9; echo ---; tail -5 logs/runner.log; free -m | sed -n 2p
h=$(git -C ../RealmGDX rev-parse origin/claude/cloud-hub:docs/cloud/INBOX_GT9.md origin/claude/cloud-hub:docs/cloud/gate/QUEUE.md | tr '\n' ' '); [ "$h" = "$(cat state/h_in 2>/dev/null)" ] || { echo "$h" > state/h_in; echo "== INBOX/QUEUE CHANGED"; git -C ../RealmGDX show origin/claude/cloud-hub:docs/cloud/INBOX_GT9.md | tail -4 | cut -c1-1600; }
python3 open.py | grep -E 'ui-r29-second|prod-people-|nature-r29|weapons-r29|cloud-n-r29|perf-days' | grep -vE '^1229_1|^1229_2|^1230_00[0-5]|^1230_0321' | cut -c1-260
ps -eo rss,etimes,args | grep 'godot --head' | grep -v grep | awk '{print $1/1e6,$2,$NF}'
