#!/usr/bin/env python3
"""setenv.py REQ K=V : sets an environment for every job of REQ"""
import sys,json
k,v=sys.argv[2].split('=',1); f='/home/user/gt6/jobs.jsonl'; L=[json.loads(l) for l in open(f)]
for j in L:
    if j['req']==sys.argv[1]: j['env']={k:v}
open(f+'.tmp','w').writelines(json.dumps(j)+'\n' for j in L); import os; os.replace(f+'.tmp',f)
