#!/usr/bin/env python3
"""unprobe.py REQ: the rows, jobs and files of all probes and trials of REQ go away."""
import json,os,subprocess,sys
W='/home/user/w/';R=sys.argv[1];rs=[];d=open(W+'drop.jsonl','a')
for l in open(W+'results.jsonl'):
    x=json.loads(l)
    if x['req']==R and x['label'].startswith('probe: '): d.write(json.dumps(dict(req=R,label=x['label']))+'\n'); continue
    rs.append(l)
open(W+'results.jsonl.n','w').writelines(rs);os.replace(W+'results.jsonl.n',W+'results.jsonl')
for t in {json.loads(l)['tree'] for l in open(W+'jobs.jsonl') if R in l}:
    for f in subprocess.run(['git','-C',W+t,'diff','--name-only','--diff-filter=A'],capture_output=True,text=True).stdout.split():
        if f.endswith('_probe.gd'): subprocess.run(['git','-C',W+t,'rm','-q','--cached','-f',f]); os.remove(W+t+'/'+f)
