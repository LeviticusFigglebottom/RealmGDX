#!/bin/bash
# reds.sh [minutes] : the red lines of my reds of the last N minutes
python3 - ${1:-60} <<'P' | while read f; do echo "## ${f##*/}"; grep -hE 'FAIL|SCRIPT ERROR|SUMMARY|\bRED\b' "$f" | grep -vE '\b0 (FAIL|fail)' | cut -c1-420 | head -9; done
import json,sys,time
for l in open('/home/user/gt10/results.jsonl'):
    r=json.loads(l)
    if r['rc'] not in (0,-1,-2) and r['t0']+r['secs']>time.time()-60*int(sys.argv[1]): print(r['log'])
P
