#!/usr/bin/env python3
"""open_core.py : rows of the full batch no page of the request has a table row or verdict for, by part, from the end"""
import re,subprocess
g=lambda *a: subprocess.run(['git','-C','/home/user/RealmGDX',*a],capture_output=True,text=True).stdout
g('fetch','-q','origin','claude/cloud-hub'); H='origin/claude/cloud-hub'
P={f:g('show',H+':'+f) for f in g('ls-tree','--name-only',H,'docs/cloud/gate/').split() if 'RES_1229_222413_lead-core' in f}
done=set();named={}
for f,t in P.items():
    gt=re.search(r'_(gt\d+)',f)[1]
    for l in t.splitlines():
        if l.startswith('|') or re.match(r'\s*- `?test_',l): done|=set(re.findall(r'\btest_\w+',l))
        else:
            for s in re.findall(r'\btest_\w+',l): named.setdefault(s,set()).add(gt)
    
for p in range(1,7):
    o=[]
    for n,l in enumerate(open('/home/user/t/core.txt'),1):
        m=re.search(r'/(\w+)\.gd',l)
        if m and (n-1)%6+1==p and m[1] not in done: o.append((n,m[1],','.join(sorted(named.get(m[1],[])))))
    print('part',p,len(o)); print('   ',' '.join(f'{n}:{s}[{w}]' for n,s,w in reversed(o)))
