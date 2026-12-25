#!/usr/bin/env python3
"""r0.py REQ suite...: the same sha once with REALM_REGION=0"""
import sys,json; sys.path.insert(0,'/home/user/gt9'); import runner
q,*s=sys.argv[1:]; L=[json.loads(l) for l in open('/home/user/gt9/jobs.jsonl')]
with open('/home/user/gt9/jobs.jsonl','a') as f:
    for x in s:
        j=dict([k for k in L if k['req']==q and k['suite']==x and not k.get('tag')][0]); d='/home/user/w/'+j['commit'][:8]
        p=runner.find(d,x); ff=runner.fixed(d+'/game/'+p)
        j.update(tag='REALM_REGION=0',prio=-2,id=j['id']+'REGION0',cmd='REALM_REGION=0 exec %s --headless %s --path game --script res://%s'%(runner.G,'--fixed-fps '+ff if ff else '',p)); f.write(json.dumps(j)+'\n'); print('added',j['id'])
