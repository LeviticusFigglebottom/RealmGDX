#!/usr/bin/env python3
"""probe.py REQ SUITE LABEL KEEP < pairs as python list [(old,new),...]: a printing copy of a suite, queued first."""
import json,os,subprocess,sys
W='/home/user/w/';R,S,LB,K=sys.argv[1:5];sub=eval(sys.stdin.read())
J=[json.loads(l) for l in open(W+'jobs.jsonl')];q=[x for x in J if x['req']==R and x['label']==S][0];T=W+q['tree']+'/'
f=subprocess.run(['git','-C',T,'ls-files',f'game/**/{S}.gd'],capture_output=True,text=True).stdout.split()[0]
t=open(T+f).read()
for a,b in sub: assert t.count(a)==1,(a,t.count(a)); t=t.replace(a,b)
g=f.replace('.gd','_probe.gd');open(T+g,'w').write(t);subprocess.run(['git','-C',T,'add','-N',g])
J.append(dict(q,suite=S+'_probe',label='probe: '+LB,prio=1e-7,keep=K));open(W+'jobs.jsonl.n','w').write(''.join(json.dumps(x)+'\n' for x in J));os.replace(W+'jobs.jsonl.n',W+'jobs.jsonl')
