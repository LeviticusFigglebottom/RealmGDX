# The Hedgefolk board of the barrow (claude/cloud-y-twice-c, barrow_game.gd): solved without guessing. A working sketch, in no test.
from g import *
random.seed(11)
def near(f,p): return [(p[0]+a,p[1]+b) for a in(-1,0,1) for b in(-1,0,1) if (a or b) and (p[0]+a,p[1]+b) in f]
def solve(f,king,goal):
    bad={p for p,c in f.items() if c=='x'}
    been={king}; known={king:sum(q in bad for q in near(f,king))}; safe=set(); mine=set(); subs=0; walked=1
    while goal not in been:
        ch=True
        while ch:
            ch=False
            cons=[]
            for p,n in known.items():
                u=frozenset(q for q in near(f,p) if q not in known and q not in mine and q not in safe)
                n2=n-sum(q in mine for q in near(f,p))
                if u: cons.append((u,n2))
            for u,n in cons:
                if n==0 and not u<=safe: safe|=u; ch=True
                if n==len(u) and not u<=mine: mine|=u; ch=True
            for u,n in cons:
                for v,m in cons:
                    if u<v:
                        d=v-u
                        if m-n==0 and not d<=safe: safe|=d; ch=True; subs+=1
                        if m-n==len(d) and not d<=mine: mine|=d; ch=True; subs+=1
        nx=[q for q in safe if q not in known and any((q[0]+a,q[1]+b) in known for a,b in W)]
        if not nx: return None
        for q in nx: known[q]=sum(r in bad for r in near(f,q)); been.add(q); walked+=1
    return walked,subs,len(mine)
best=[]
for t in range(60000):
    m=[['.']*7 for _ in range(7)]; m[6][3]='@'; m[0][3]='o'
    n=random.choice([8,9,10])
    while n:
        x,y=random.randrange(7),random.randrange(6)
        if m[y][x]=='.' : m[y][x]='x'; n-=1
    f={(x-3,y-3):m[y][x] for x in range(7) for y in range(7)}
    r=solve(f,(0,3),(0,-3))
    if not r: continue
    if 'x' not in [m[y][3] for y in range(1,6)]: continue
    g=G('sleep',[''.join(q) for q in m]); a,_=g.bfs()
    best.append((len(a[0])*2+r[1]-abs(r[1]-2)*2,len(a[0]),r,[''.join(q) for q in m]))
best.sort(key=lambda r:-r[0])
for b in best[:5]: print(b[:3]); print('\n'.join('  |'+q+'|' for q in b[3]))
print(len(best))
