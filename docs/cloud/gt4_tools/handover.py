#!/usr/bin/env python3
"""handover.py REQBASE [show]: suites of mine in REQBASE_gt4, not begun, that another runner's page names as taken from my list ("for GT4"): dropped here."""
import json,re,sys,glob,os
W='/home/user/w/';B=sys.argv[1];R=B+'_gt4';L=lambda f:[json.loads(l) for l in open(W+f) if l.strip()]
d={x['label'] for x in L('results.jsonl')+L('drop.jsonl') if x['req']==R};st=open(W+'state').read();n=0
for x in L('jobs.jsonl'):
    s=x['label']
    if x['req']!=R or s in d or s in st or not s.startswith('test_'): continue
    for f in glob.glob(W+f'hub/docs/cloud/gate/RES_{B}_gt*.md'):
        if f.endswith('_gt4.md'): continue
        if any('for GT4' in l and re.search(r'\b'+s+r'\b',l) for l in open(f)):
            d.add(s);n+=1;print(f[-6:-3],s)
            if len(sys.argv)<3: open(W+'drop.jsonl','a').write(json.dumps(dict(req=R,label=s,by=f[-6:-3]))+'\n')
            break
print('given up:',n)
