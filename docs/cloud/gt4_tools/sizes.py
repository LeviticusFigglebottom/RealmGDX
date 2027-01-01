#!/usr/bin/env python3
"""sizes.py: give every job that has not run its memory, from the peaks seen (suite's highest + 0.5 GB, unknown 4.7)."""
import json,os
W='/home/user/w/'
R=[json.loads(l) for l in open(W+'results.jsonl')]
P={}
for r in R: P[r['suite']]=max(P.get(r['suite'],0),r['peak'])
D={(r['req'],r['label']) for r in R}|{(x['req'],x['label']) for x in map(json.loads,open(W+'drop.jsonl'))}
o=[]
for l in open(W+'jobs.jsonl').read().splitlines():
    j=json.loads(l)
    if j.get('mem')!=99 and (j['req'],j['label']) not in D and ('mem' not in j or j.get('auto')) and j['suite'] not in('data_tools','overhaul'):
        j['mem']=round(P[j['suite']]+0.2,1) if P.get(j['suite'],0)>0.4 else 4.7; j['auto']=1
        print(j['label'],j['mem'])
    o.append(json.dumps(j))
open(W+'jobs.jsonl.new','w').write('\n'.join(o)+'\n'); os.replace(W+'jobs.jsonl.new',W+'jobs.jsonl')
