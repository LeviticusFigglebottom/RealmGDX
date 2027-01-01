#!/bin/bash
# st.sh : every result, what is open, what runs
cd /home/user/gt10; python3 - <<'P'
import json
R={};J=[json.loads(l) for l in open('jobs.jsonl')]
for l in open('results.jsonl'): r=json.loads(l);R[r['id']]=r
for j in J[-60:]:
    r=R.get(j['id']); print(j['req'][5:28],j['commit'][:8],j['suite'],j.get('tag',''),'|',(f"rc {r['rc']} {r['secs']}s {r.get('peak')}GB" if r else 'open'))
P
ps -eo rss,etimes,args | grep -- '--script' | grep -v grep | sed 's/ [^ ]*godot .*res:/ /'; free -g | sed -n 2p; tail -2 logs/runner.log | cut -c1-200
