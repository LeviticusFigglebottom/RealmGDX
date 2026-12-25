#!/bin/bash
# tick.sh [s]: wait, then red lines, open requests, inbox/queue news
cd /home/user/gt9; n=$(wc -l < results.jsonl); ./wait.sh ${1:-560} | grep -v OOM
tail -n +$((n+1)) results.jsonl | python3 -c 'import sys,json,re
for l in sys.stdin:
    r=json.loads(l)
    if r["rc"]==0 or not r.get("log"): continue
    L=[x for x in open(r["log"],errors="replace").read().splitlines() if re.search(r"\bFAIL|SCRIPT ERROR|\d+ passed|checks",x)]
    print("RED",r["id"]); print("\n".join("   "+x[:420] for x in L[:8]))'
[ $(df --output=avail -BG / | tail -1 | tr -dc 0-9) -lt 18 ] && (setsid nohup python3 clean.py >> logs/clean.log 2>&1 &)
echo "-- open:"; python3 open.py 245959 | awk '$1>="1225_035"' | cut -c1-420
for f in INBOX_GT9.md gate/QUEUE.md; do h=$(git -C ../RealmGDX rev-parse origin/claude/cloud-hub:docs/cloud/$f); o=$(cat state/h_${f##*/} 2>/dev/null); [ "$h" = "$o" ] || { echo "CHANGED $f"; echo $h > state/h_${f##*/}; git -C ../RealmGDX show origin/claude/cloud-hub:docs/cloud/$f | tail -6 | cut -c1-700; }; done
