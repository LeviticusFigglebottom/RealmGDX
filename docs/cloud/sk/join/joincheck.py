#!/usr/bin/env python3
"""joincheck.py REPO MERGE: every file both sides touched; multiset of lines each side added/removed must survive."""
import subprocess,sys,json
from collections import Counter
r,m=sys.argv[1:3]
def g(*a): return subprocess.run(['git','-C',r,*a],capture_output=True).stdout
def t(*a): return g(*a).decode('utf8','replace')
P=t('rev-list','--parents','-n1',m).split(); M,A,B=P[:3]
bases=t('merge-base','--all',A,B).split(); base=bases[0]
fa=set(t('diff','--no-renames','--name-only',base,A).split('\n'))-{''}; fb=set(t('diff','--no-renames','--name-only',base,B).split('\n'))-{''}
def L(c,f): return Counter(x.strip() for x in t('show',f'{c}:{f}').split('\n') if x.strip())
both=sorted(fa&fb); bad=0
for f in both:
    o,a,b,x=Counter(),L(A,f),L(B,f),L(M,f)
    for bb in bases: o|=L(bb,f)
    if x==a and x==b: continue
    out=[]
    for n,s,other in(('ours',a,b),('theirs',b,a)):
        for l in set(o)|set(s):
            d=s[l]-o[l]; do=other[l]-o[l]; want=o[l]+d+do
            if d>0 and x[l]<min(want,s[l]): out.append((n+' ADDED, now missing',l))
            if d<0 and x[l]>max(s[l]+max(do,0),0): out.append((n+' REMOVED, back again',l))
    if out:
        bad+=1; print('==',f)
        for k,l in out[:40]: print('  ',k,'|',l[:190])
# one side only: must be exactly that side's blob
T=lambda c:dict((l.split('\t')[1],l.split()[2]) for l in t('ls-tree','-r',c).split('\n') if l)
ta,tb,tm=T(A),T(B),T(M)
for f in fa-fb:
    if tm.get(f)!=ta.get(f): bad+=1; print('!! only ours touched it, differs:',f)
for f in fb-fa:
    if tm.get(f)!=tb.get(f): bad+=1; print('!! only theirs touched it, differs:',f)
def dup(p):
    d=[]; 
    for k,_ in p:
        if k in d: print('!! doubled key',k,'in',cur)
        d.append(k)
    return dict(p)
for f in both:
    if f.endswith('.json') and f in tm:
        cur=f
        try: json.loads(t('show',f'{M}:{f}'),object_pairs_hook=dup)
        except Exception as e: bad+=1; print('!! json',f,e)
print(f'{M[:10]} both={len(both)} files to read={bad}')
