#!/usr/bin/env python3
"""again.py REQ SUITE [PRIO]: a red suite once more, next in the queue."""
import json,os,sys
W='/home/user/w/';J=[json.loads(l) for l in open(W+'jobs.jsonl')];R,S=sys.argv[1:3];q=[x for x in J if x['req']==R and x['label']==S][0]
pk=max([json.loads(l)['peak'] for l in open(W+'results.jsonl') if f'"suite": "{q["suite"]}"' in l]+[4.5])
J.append(dict(q,label=S+' (again)',prio=float(sys.argv[3]) if len(sys.argv)>3 else 1e-6,mem=round(pk+.3,1)));open(W+'jobs.jsonl.n','w').write(''.join(json.dumps(x)+'\n' for x in J));os.replace(W+'jobs.jsonl.n',W+'jobs.jsonl')
