# share.py name=log ...: sentences heard per world, numbers out, buttons and prices left out; pairwise overlap
import sys,re
S={}
def norm(t):
    t=re.sub(r'\d+([.,:]\d+)*','#',t.lower()); return re.sub(r'\s+',' ',t).strip()
for a in sys.argv[1:]:
    n,f=a.split('=',1); s=set()
    for l in open(f,errors='replace'):
        if not l.startswith('[said] '): continue
        q=l[7:].split(' | ',2)
        if len(q)<3: continue
        t=norm(q[2])
        if '[' in t or 'copper' in t or len(t)<25: continue
        s.add(t)
    S[n]=s
print('%-14s %5s '%('','all')+' '.join('%8s'%n[:8] for n in S))
for a in S: print('%-14s %5d '%(a,len(S[a]))+' '.join('%8d'%len(S[a]&S[b]) for b in S))
al=set.intersection(*S.values()); print('in every one:',len(al)); [print('  *',t[:200]) for t in sorted(al)]
for a in S:
    o=S[a]-set.union(*[S[b] for b in S if b!=a and b.rstrip('2')!=a.rstrip('2')] or [set()])
    print('== only',a,len(o)); [print('   -',t[:220]) for t in sorted(o)[:60]]
