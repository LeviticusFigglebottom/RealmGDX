#!/usr/bin/env python3
"""one line for each red whose repeats are all in: first, once more, base"""
import json
R={json.loads(l)['id']:json.loads(l) for l in open('results.jsonl')}
J={json.loads(l)['id'] for l in open('jobs.jsonl')}
for i,r in R.items():
    q=i.split('|')
    if r["rc"] in (0,-2) or q[4] in('once more','base','REALM_TEST_AS_BEFORE=1'): continue
    a='|'.join(q[:4]+['once more']); b=next((k for k in J if k.split('|')[0]==q[0] and k.split('|')[2:]==q[2:4]+['base']),'')
    if any(k in J and k not in R for k in (a,b)): continue
    if a not in J: print(q[0],q[1],q[2],'red rc',r['rc'],r.get('err','')[:200]); continue
    print(q[0],q[2],'first rc',r['rc'],'%ds'%r['secs'],'| again rc',R[a]['rc'],'| base rc',R[b]['rc'] if b in R else '-')
