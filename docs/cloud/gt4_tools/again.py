#!/usr/bin/env python3
"""again.py SUITE...: a time red of z-b9-core once more, alone, at the end."""
import json,sys
f=open('/home/user/w/jobs.jsonl','a')
for s in sys.argv[1:]: f.write(json.dumps(dict(req='1225_111441_z-b9-core_gt4',tree='8858bd92',suite=s,label=s+', once more alone',prio=1.95,mem=4.9,limit=2400,alone=True))+'\n')
