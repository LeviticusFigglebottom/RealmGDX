#!/usr/bin/env python3
"""move.py REQ NEWCOMMIT [drop suite ...]: rows of REQ not started yet go to NEWCOMMIT; named suites are dropped"""
import json,sys
H='/home/user/gt6/';req,N,*drop=sys.argv[1:]; log=open(H+'logs/runner.log').read(); L=[]
for l in open(H+'jobs.jsonl'):
    j=json.loads(l)
    if j['req']==req and 'start '+j['id']+'\n' not in log:
        if j['suite'] in drop: print('drop',j['id']); continue
        j['commit']=N; j['id']='|'.join([j['req'],N[:8],j['suite'],j['args'],str(j.get('tag',''))]); print(j['id'])
    L.append(json.dumps(j)+'\n')
open(H+'jobs.tmp','w').writelines(L); import os; os.replace(H+'jobs.tmp',H+'jobs.jsonl')
