# The boards of the altar (data/surfacing/moments/sacrificial_altar.json, peoples): found by chance and breadth-first search, the same laws as the script. python3 tools/moments/altar_boards.py <out.json>
import random,sys,json
from collections import deque
H=4; W={'R':(1,0),'L':(-1,0),'F':(0,1),'B':(0,-1)}
def free(f,bl): return max(abs(f[0]),abs(f[1]))<=H and f not in bl
def allgo(them,w,bl):
    order=sorted(range(len(them)),key=lambda i:-(them[i][0]*w[0]+them[i][1]*w[1])); out=list(them); held=set()
    for i in order:
        to=(them[i][0]+w[0],them[i][1]+w[1])
        if not free(to,bl) or to in held: to=them[i]
        out[i]=to; held.add(to)
    return out
def play(s,w,bl,law):
    k0,them,last=s; k=(k0[0]+w[0],k0[1]+w[1])
    if not free(k,bl): return None
    them=list(them); out=them; nl=(0,0)
    if law=='mirror': out=allgo(them,(-w[0],w[1]),bl)
    elif law=='turn': out=allgo(them,(-w[1],w[0]),bl)
    elif law=='late': out=allgo(them,last,bl) if last!=(0,0) else them; nl=w
    elif law=='two': out=allgo(allgo(them,w,bl),w,bl)
    elif law=='slide':
        for _ in range(2*H):
            n=allgo(out,w,bl)
            if n==out: break
            out=n
    elif law=='rank':
        n=[(a+w[0],b+w[1]) for a,b in them]; out=n if all(free(f,bl) for f in n) else them
    elif law=='split':
        h=(len(them)+1)//2; a,b=them[:h],them[h:]
        a=allgo(a,w,bl|set(b)); b=allgo(b,(-w[0],-w[1]),bl|set(a)); out=a+b
    elif law=='file':
        out=[k0]+them[:-1]
    elif law=='push':
        if k in them:
            to=(k[0]+w[0],k[1]+w[1])
            if not free(to,bl) or to in them: return None
            out=[to if f==k else f for f in them]
    if k in out: return None
    return (k,tuple(out),nl)
def bfs(s,bl,pits,law,most):
    seen={s:0}; q=deque([(s,'')]); n=0; best=None; cnt=0
    while q:
        x,p=q.popleft(); n+=1
        if n>7000: return None
        if best and len(p)>=len(best): break
        if len(p)>=most: continue
        for c,w in W.items():
            t=play(x,w,bl,law)
            if t is None: continue
            if set(t[1])==pits:
                cnt+=1
                best=best or p+c
                continue
            if t not in seen: seen[t]=1; q.append((t,p+c))
    return best and (best,cnt,n)
def gen(law,nh,ns,lo,hi,seed):
    r=random.Random(seed); home=(0,1); cells=[(x,y) for x in range(-H,H+1) for y in range(-H,H+1)]
    for tries in range(200000):
        ok=[c for c in cells if c not in((0,0),home) and abs(c[0])+abs(c[1]-1)>0]
        st=r.sample([c for c in ok if not(c[1]==1 and c[0]<0) and c!=(0,2)],ns); bl=set(st)|{(0,0)}
        rest=[c for c in ok if c not in bl]
        if law=='file':
            hs=[]; cur=home
            for _ in range(nh):
                nb=[(cur[0]+a,cur[1]+b) for a,b in W.values()]; nb=[c for c in nb if c in rest and c not in hs]
                if not nb: break
                cur=r.choice(nb); hs.append(cur)
            if len(hs)<nh: continue
        elif law=='rank':
            a=r.choice([c for c in rest if max(map(abs,c))<=3]); hs=[a,(a[0]+1,a[1]),(a[0],a[1]+1),(a[0]+1,a[1]+1)][:nh]
            if any(h not in rest for h in hs): continue
        else: hs=r.sample(rest,nh)
        if law=='push' and any(max(map(abs,h))>=4 for h in hs): continue
        s=(home,tuple(hs),(0,0)); x=s; L=r.randint(lo,hi+4)
        for _ in range(L):
            t=[play(x,w,bl,law) for w in W.values()]; t=[y for y in t if y]
            if not t: break
            x=r.choice(t)
        pits=set(x[1])
        if len(pits)!=nh or pits==set(hs) or pits&bl or x[0] in pits: continue
        if law=='push' and len(pits&set(hs))>0: continue
        b=bfs(s,bl,pits,law,hi)
        if not b or len(b[0])<lo or b[1]>2: continue
        if len(set(b[0]))<3: continue
        return dict(law=law,altar=[[0,0]],home=[[0,1]],stones=sorted(map(list,st)),hoods=list(map(list,hs)),hollows=sorted(map(list,pits)),way=b[0]),b
if __name__=='__main__':
    out={}
    for who,law,nh,ns,lo,hi in [('fjordfolk','slide',3,6,5,8),('clanfolk','split',4,6,7,10),('fenfolk','late',3,6,7,10),('imperial','rank',4,7,8,11),('wellfolk','two',3,6,6,9),('forgefolk','push',2,4,9,11),('steppe_riders','turn',4,6,7,10),('hedgefolk','mirror',4,6,7,10),('canopy_kin','file',5,8,8,11)]:
        g,b=gen(law,nh,ns,lo,hi,hash(who)%1000 if False else len(who)*7+nh); out[who]=g; print(who,law,b,g['stones'],g['hoods'],g['hollows'],flush=True)
    json.dump(out,open(sys.argv[1],'w'))
