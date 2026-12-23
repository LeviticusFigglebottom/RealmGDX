#!/bin/bash
# one look at everything: tick.sh N  (last N results, reds of all open answers but the core's old ones, new requests, inbox tail)
cd /home/user/gt7; ./look.sh ${1:-10}; for r in $(grep MINE open.txt | awk '{print $2}'); do cat /home/user/hub/docs/cloud/gate/REQ_$r; done
python3 - <<'P'
import json
known=open('known_red.txt').read().split()
for l in open('results.jsonl'):
    o=json.loads(l)
    if (o['rc']!=0 or o['se']) and not o['id'].endswith('_base') and o['id'] not in known: print('RED',o['end'],o['tree'],o['suite'],'rc',o['rc'],o['id'],'\n    '+'\n    '.join(x[:330] for x in (o['fails'] or o['tail'])[:6]))
P
grep -c . inbox_seen 2>/dev/null >/dev/null; diff inbox_seen /home/user/hub/docs/cloud/INBOX_GT7.md | grep '^>' ; cp /home/user/hub/docs/cloud/INBOX_GT7.md inbox_seen
