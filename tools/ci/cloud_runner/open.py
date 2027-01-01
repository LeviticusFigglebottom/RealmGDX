#!/usr/bin/env python3
"""open.py [n] : suites no RES names, newest request first; a suite asked again later on the same branch is left out"""
import re,glob,sys
g='/home/user/hub/docs/cloud/gate/';I={}
for q in sorted(glob.glob(g+'REQ_1231_*.md')+glob.glob(g+'REQ_01*.md')):
    t=open(q,errors='replace').read();b=re.search(r'^- branch: *(\S+)',t,re.M);s=re.search(r'^- suites: (.*)$',t,re.M)
    I[q[len(g)+4:-3]]=(b[1] if b else '',list(dict.fromkeys(re.findall(r'test_[a-z0-9_]+',s[1]))) if s else [])
Y=lambda n:('0' if n[:2]>'06' else '1')+n      # the year turns: 0101 comes after 1231
k=0
for n in sorted(I,key=Y,reverse=True):
    b,S=I[n];R=' '.join(open(f,errors='replace').read() for f in glob.glob(g+'RES_'+n+'*.md'));L={x for m,(bb,ss) in I.items() if bb==b and Y(m)>Y(n) for x in ss}
    o=[s for s in S if not re.search(r'\b%s\b'%s,R) and s not in L]
    if o:
        print(n,'[%s]'%b[7:],len(o),' '.join(o)[:260]);k+=1
        if k>=int(sys.argv[1] if len(sys.argv)>1 else 25): break
