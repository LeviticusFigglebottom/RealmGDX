#!/usr/bin/env python3
"""redo.py ROW...: queue a core row once more and on 86ae5988 (when the file is there)."""
import json,sys,subprocess
W='/home/user/w/';L=[json.loads(l) for l in open(W+'jobs.jsonl')]
have=set(subprocess.run(['git','-C',W+'86ae5988','ls-files','game'],capture_output=True,text=True).stdout.split())
have={x.rsplit('/',1)[-1][:-3] for x in have}
with open(W+'jobs.jsonl','a') as f:
    for n in sys.argv[1:]:
        j=next(j for j in L if j['req'].startswith('1229_222413') and j['label'].startswith(f'row {n}:'))
        pk=max([r['peak'] for r in map(json.loads,open(W+'results.jsonl')) if r['suite']==j['suite']] or [4])
        for tr,t in ((j['tree'],', once more'),('86ae5988',' on 86ae5988')):
            if tr=='86ae5988' and j['suite'] not in have: print(n,'not on 86ae5988: new'); continue
            f.write(json.dumps(dict(j,tree=tr,label=j['label']+t,prio=0.4,mem=round(pk+.5,1)))+'\n'); print('queued',j['label']+t)
