#!/usr/bin/env python3
"""drop.py <req> <why> suite...: takes suites not begun out of the list and says so in the RES"""
import sys,json,re,os
q,why,*s=sys.argv[1:]; run=open('logs/runner.log').read(); L=[json.loads(l) for l in open('jobs.jsonl')]
out=[j for j in L if j['req']==q and j['suite'] in s and 'start '+j['id'] not in run]; keep=[j for j in L if j not in out]
open('jobs.jsonl','w').writelines(json.dumps(j)+'\n' for j in keep); n='notes/%s.md'%q; t=open(n).read()
for j in out: t=re.sub(r'(, )?\b%s\b(?=[,.])'%j['suite'],'',t,count=1)
t=t.replace('UTC: , ','UTC: '); open(n,'w').write(t.rstrip()+'\n'+why+'\n'); print('dropped',[j['suite'] for j in out],'left',sum(j['req']==q for j in keep))
