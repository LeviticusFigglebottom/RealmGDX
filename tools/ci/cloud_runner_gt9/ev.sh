#!/bin/bash
# ev.sh [s]: returns on a red, own list low, a dead runner, INBOX/QUEUE change, a people or perf-days request, or after s seconds
cd /home/user/gt9; n=$(wc -l < results.jsonl); s0=$(wc -l < state/seen); t=$(( $(date +%s)+${1:-1700} )); low=${2:-5}; l0=$(python3 left.py)
while [ $(date +%s) -lt $t ]; do sleep 5
 tail -n +$((n+1)) results.jsonl | grep -v '|base' | grep -qv '"rc": 0,' && [ $(wc -l < results.jsonl) -gt $n ] && break
 l=$(python3 left.py); [ $l -lt $low ] && [ $l -lt $l0 ] && break
 pgrep -f 'runner.py$' >/dev/null || break
 pgrep -f "godot --headless" >/dev/null && idle=0 || idle=$((${idle:-0}+1)); [ ${idle:-0} -gt 24 ] && { echo BOX IDLE; break; }
done
date -u; pgrep -f 'runner.py$' >/dev/null || echo RUNNER DEAD
tail -n +$((n+1)) results.jsonl | python3 -c 'import sys,json,re
for l in sys.stdin:
    r=json.loads(l); print(r["id"].split("|",1)[1],"rc",r["rc"],r["secs"],r.get("peak"),"CUT" if r.get("cut") else "",r.get("err","")[-300:])
    if r["rc"] and r.get("log"):
        for x in [x for x in open(r["log"],errors="replace").read().splitlines() if re.search(r"\bFAIL|SCRIPT ERROR|checks",x)][:10]: print("    ",x[:420])'
echo "left $(python3 left.py)"; tail -n +$((s0+1)) state/seen | cut -d" " -f2 | xargs -n1 basename 2>/dev/null; grep -E "FAILED|Trace|OOM|render" logs/runner.log | tail -2; df -h / | tail -1
