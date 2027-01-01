#!/usr/bin/env python3
"""leftall.py [since, e.g. 1230_08]: suites of each request that no RES page of it names. Reads the hub in one git call."""
import subprocess,sys,re
H='origin/claude/cloud-hub'; since=sys.argv[1] if len(sys.argv)>1 else '1230_08'
g=lambda *a,**k:subprocess.run(['git','-C','/home/user/w/hub',*a],capture_output=True,text=True,errors='replace',**k).stdout
g('fetch','-q','origin','claude/cloud-hub')
L=[l.split('/')[-1] for l in g('ls-tree','--name-only',H,'docs/cloud/gate/').split()]
yr=lambda s:('1' if s[:2]<'07' else '0')+s      # January comes after December
rq=sorted((l[4:-3] for l in L if l.startswith('REQ_') and re.match(r'\d{4}_',l[4:]) and yr(l[4:])>=yr(since)),key=yr)
def show(names):
    p=subprocess.run(['git','-C','/home/user/w/hub','cat-file','--batch'],input=''.join(f'{H}:docs/cloud/gate/{n}\n' for n in names).encode(),capture_output=True).stdout
    out={};i=0
    for n in names:
        e=p.index(b'\n',i); s=int(p[i:e].split()[-1]); out[n]=p[e+1:e+1+s].decode(errors='replace'); i=e+1+s+1
    return out
T=show([f'REQ_{r}.md' for r in rq]); RS={r:[l for l in L if l.startswith('RES_'+r) and re.match(r'(_gt\w+)?\.md$',l[4+len(r):])] for r in rq}
A=show(sum(RS.values(),[]))
for r in rq:
    t=T[f'REQ_{r}.md']
    if 'WITHDRAWN' in t: continue
    s=[x for l in re.findall(r'^- suites:.*(?:\n(?!- |#).*)*',t,re.M) for x in re.findall(r'test_\w+|\b(?:core|full|data_tools|overhaul|caches)\b',l)]
    named='\n'.join(A[n] for n in RS[r]); free=set(x for n in RS[r] for l in re.findall(r'(?i)free for all again.*',A[n]) for x in re.findall(r'test_\w+',l)); named2='\n'.join(re.sub(r'(?i).*free for all again.*','',A[n]) if not re.search(r'(?i)free for all again',A[n]) else '' for n in RS[r])
    left=[x for x in dict.fromkeys(s) if not re.search(r'\b'+x+r'\b',named2 if x in free else named)]
    b=re.search(r'^- branch: *(\S+)',t,re.M); c=re.search(r'^- commit: *(\w+)',t,re.M)
    if left or (not s and not RS[r]): print(r,b and b[1],c and c[1][:10],f'{len(left)}/{len(s)}',[n[4+len(r)+1:-3] for n in RS[r]],' '.join(left) or " ".join(t[:900].split()))
