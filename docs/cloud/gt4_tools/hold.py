#!/usr/bin/env python3
"""hold.py on|off: jobs of prio 5 and lower wait (mem 99) or go again."""
import json,os,sys
W='/home/user/w/';L=[json.loads(l) for l in open(W+'jobs.jsonl')]
for j in L:
    if j.get('prio',0)>=float(sys.argv[2] if len(sys.argv)>2 else 3):
        if sys.argv[1]=='on' and j.get('mem')!=99: j['was']=j.get('mem',4.7); j['mem']=99
        elif sys.argv[1]=='off' and j.get('mem')==99: j['mem']=j.pop('was')
open(W+'jobs.jsonl.n','w').write(''.join(json.dumps(j)+'\n' for j in L)); os.replace(W+'jobs.jsonl.n',W+'jobs.jsonl')
