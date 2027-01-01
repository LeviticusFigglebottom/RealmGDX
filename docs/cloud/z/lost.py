#!/usr/bin/env python3
# lost.py REPO BASE HEAD : for every merge on HEAD's first parents since BASE, in each file settled by hand: lines one side added (against the
# merge base) that stand nowhere in the result. A line may be gone for a reason: this only says where to look.
import subprocess,sys,collections
repo,base,head=sys.argv[1:4]
def g(*a): return subprocess.run(['git','-C',repo,*a],capture_output=True,text=True,errors='replace').stdout
show={}
def lines(rev,f):
    k=(rev,f)
    if k not in show: show[k]=[l.strip() for l in g('show',f'{rev}:{f}').split('\n') if len(l.strip())>3]
    return show[k]
tot=0
for m in g('log','--first-parent','--merges','--format=%h',f'{base}..{head}').split():
    fs=[f for f in g('show','--remerge-diff','--format=','--name-only',m).split('\n') if f]
    if not fs: continue
    ps=g('log','-1','--format=%p',m).split(); b=g('merge-base',ps[0],ps[1]).strip(); sub=g('log','-1','--format=%s',m).strip()
    for f in fs:
        R=collections.Counter(lines(m,f)); B=collections.Counter(lines(b,f))
        for side,p in (('ours',ps[0]),('theirs',ps[1])):
            lost=[]; P=collections.Counter(lines(p,f))
            for l,n in P.items():
                if n>B.get(l,0) and R.get(l,0)<n-0 and R.get(l,0)<=B.get(l,0): lost.append(l)
            if lost:
                tot+=len(lost); print(f'{m} {sub[:34]:34} {f} [{side}] {len(lost)}')
                for l in lost[:6]: print('      ',l[:210])
print('lines to look at:',tot)
