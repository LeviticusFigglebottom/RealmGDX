#!/usr/bin/env python3
"""toolreq.py : for every res/<req>/LINES file (a regex per request) keeps NOTE.md = TABLE lines + HEAD.md + every matching line whole, also of runs that go on. push.py sends it when it changes."""
import glob,os,re,time
W='/home/user/w/res/'
while True:
    for lf in glob.glob(W+'*/LINES'):
        d=os.path.dirname(lf); rx=re.compile(open(lf).read().strip()); T=[]; A=[]
        for f in sorted(glob.glob(d+'/*.log')):
            L=open(f,errors='replace').read().split('\n')[:-1]; n=os.path.basename(f)[:-4]; run=not os.path.exists(f[:-4]+'.json'); M=[]; blk=False
            for l in L:
                if (l.startswith('ROOST') or 'before the riddles' in l): blk=True
                if rx.match(l) or 'SCRIPT ERROR' in l or (n in('roost','MY_COPY_roost') and blk): M.append(l[:60000])
            if len(M)>3000 or sum(map(len,M))>2000000: C={}; [C.__setitem__(x,C.get(x,0)+1) for x in M]; M=[(f'({c} times) ' if c>1 else '')+x for x,c in list(C.items())[:400]]
            T+=[l+('' if n.startswith('lords') else f'   [{n}]') for l in M if l.startswith('TABLE')]
            A.append((n+(' (still running)' if run else ''),M,run))
        if not T and not any(m for _,m,r in A if not r): continue
        h=open(d+'/HEAD.md').read()+'\n' if os.path.exists(d+'/HEAD.md') else ''
        s='```\n'+'\n'.join(T)+'\n```\n\n'+h+'**Every line, whole, of the runs that have ended:**\n'+''.join(f'\n{n}\n```\n'+'\n'.join(m)+'\n```\n' for n,m,r in A if not r)
        p=d+'/NOTE.md'
        if not os.path.exists(p) or open(p).read()!=s: open(p+'.t','w').write(s); os.replace(p+'.t',p)
    time.sleep(20)
