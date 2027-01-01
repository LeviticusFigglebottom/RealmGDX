#!/bin/bash
# free.sh [pattern] : suites of the newest request of each branch that no RES names
cd /home/user/hub/docs/cloud/gate; python3 - "${1:-.}" <<'P'
import re,glob,sys
seen=set();pat=re.compile(sys.argv[1])
for q in sorted(glob.glob('REQ_1230_*.md')+glob.glob('REQ_1231_*.md')+glob.glob('REQ_01*.md'),key=lambda q:('0' if q[4:6]>'06' else '1')+q,reverse=True):
    if 'switch' in q or not pat.search(q): continue
    t=open(q,errors='replace').read(); b=(re.search(r'^- branch: *(\S+)',t,re.M) or [0,'?'])[1]; n=q[4:-3]
    S=re.findall(r'test_[a-z0-9_]+|data_tools',(re.search(r'^- suites: (.*)$',t,re.M) or [0,''])[1]); R=' '.join(open(f,errors='replace').read() for f in glob.glob(f'RES_{n}*.md'))
    o=[s for s in dict.fromkeys(S) if not re.search(r'\b%s\b'%s,R)]
    k=(b,re.sub(r'^\d+_\d+_','',n))
    if o and k not in seen: print(n,f'[{b[7:]}]',len(o),'free:',' '.join(o)[:260])
    seen.add(k)
P
