#!/bin/bash
# wait.sh [s]: returns when a suite ended red, a new request came, jobs run low, or after s seconds
cd /home/user/gt9; n=$(wc -l < results.jsonl); s0=$(wc -l < state/seen); t=$(( $(date +%s)+${1:-560} ))
while [ $(date +%s) -lt $t ]; do sleep 5
 tail -n +$((n+1)) results.jsonl | grep -qv '"rc": 0,' && [ $(wc -l < results.jsonl) -gt $n ] && break
 tail -n +$((s0+1)) state/seen | grep -qE "INBOX_GT9|QUEUE" && break
 [ $(python3 left.py) -lt 1 ] && [ $(wc -l < results.jsonl) -gt $n ] && break
done
date -u; pgrep -f 'runner.py$' >/dev/null || echo RUNNER DEAD
tail -n +$((n+1)) results.jsonl | python3 -c 'import sys,json
for l in sys.stdin: r=json.loads(l); print(r["id"],"rc",r["rc"],r["secs"],r.get("peak"),"CUT" if r.get("cut") else "")'
echo "left $(python3 left.py)"; tail -n +$((s0+1)) state/seen | cut -d' ' -f2; grep -E 'FAILED|Trace|OOM|render' logs/runner.log | tail -2
ps -eo rss,etimes,args | grep 'godot/godot --head' | grep -v grep | sed 's/.*godot --headless//' | cut -c1-110
