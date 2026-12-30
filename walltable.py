#!/usr/bin/env python3
"""walltable.py <RES request dir> [older dir]: the table by hall for test_wall_camera, beside an older run"""
import re,sys,collections
W=('WC1','WC2','WC3','WC4','WC5')
def rd(r):
    L=open(f'/home/user/w/res/{r}/test_wall_camera.log').read().splitlines()
    R=[m for m in (re.match(r'\s*\[(PASS|FAIL)\] (WC\d) :: ([^,]+), (open|indoors|the corner, open|the corner, indoors|the corner)(.*)',l) for l in L) if m]
    c=collections.OrderedDict()
    for m in R: c.setdefault((m[3],m[4]),collections.Counter())[m[2]+m[1]]+=1
    return L,R,c
L,R,c=rd(sys.argv[1]); o=rd(sys.argv[2])[2] if len(sys.argv)>2 else {}
print('| hall | place, lens | WC1 he is seen | WC2 the foe is seen | WC3 the lens stands in neither | WC4 no leap |\n|---|---|---|---|---|---|')
for k,d in c.items():
    cell=lambda w: (f"{o[k][w+'FAIL']} -> " if k in o else '')+f"{d[w+'FAIL']} of {d[w+'FAIL']+d[w+'PASS']}"
    print(f'| {k[0]} | {k[1]} | '+' | '.join(cell(w) for w in W[:4])+' |')
for w in W:
    f=sum(m[2]==w and m[1]=='FAIL' for m in R); n=sum(m[2]==w for m in R)
    if n: print(f'\n{w}: {f} of {n} red'+(f" (before {sum(d[w+'FAIL'] for d in o.values())})" if o else ''),end='')
print('\n\nEvery red row:\n```'); print('\n'.join(l.strip() for l in L if 'FAIL]' in l)); print('```\n')
