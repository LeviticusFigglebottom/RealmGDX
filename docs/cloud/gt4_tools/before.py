#!/usr/bin/env python3
"""before.py: every red suite of a t-player request of mine is asked once more with REALM_TEST_AS_BEFORE=1, next in line."""
import json,os
W='/home/user/w/';L=[json.loads(l) for l in open(W+'jobs.jsonl')];have={(j['req'],j['label']) for j in L}
add=[]
for r in map(json.loads,open(W+'results.jsonl')):
    if 't-player' not in r['req'] or '(' in r['label'] or 'PASS' in str(r.get('verdict',r)).split(' ')[0]: continue
    if r.get('rc')==0 or str(r.get('verdict','')).startswith('PASS'): continue
    k=(r['req'],r['label']+' (as before)')
    if k in have: continue
    j=[j for j in L if (j['req'],j['label'])==(r['req'],r['label'])]
    if not j: continue
    j=dict(j[-1],label=k[1],env={'REALM_TEST_AS_BEFORE':'1'},prio=0.0004); add.append(j); have.add(k); print('again as before:',k)
if add:
    open(W+'jobs.jsonl.n','w').write(''.join(json.dumps(j)+'\n' for j in L+add)); os.replace(W+'jobs.jsonl.n',W+'jobs.jsonl')
