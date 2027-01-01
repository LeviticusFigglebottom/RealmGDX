#!/usr/bin/env python3
"""WIP: the boards of the barrow (kinds/barrow_game.gd), searched breadth first. python3 -I -B tools/moments/barrow_boards.py"""
import random,sys
W=[(1,0),(-1,0),(0,1),(0,-1)]
KN=[(2,1),(2,-1),(-2,1),(-2,-1),(1,2),(1,-2),(-1,2),(-1,-2)]
def sg(a): return (a>0)-(a<0)
class G:
    def __init__(s,game,mp,**o):
        s.g=game; s.o=o; s.f={}; s.king=None; s.men=[]; s.goal=[]
        for y,r in enumerate(mp):
            for x,c in enumerate(r):
                if c==' ': continue
                p=(x-3,y-3); s.f[p]=c
                if c=='@': s.king=p
                if c=='o': s.goal.append(p)
                if c in 'acnesw' and game in('hunt','push','watch','river'): s.men.append(p)
        s.face=[ 'nesw'.index(s.f[p]) for p in s.men] if game=='watch' else []
        s.hs=[p for p,c in s.f.items() if c in 'hf']
        s.cells=sorted(s.f)
    def start(s):
        x={'once':0,'watch':0,'ember':(s.o.get('lasts',0),0),'horse':(s.o.get('most',0),0)}.get(s.g,0)
        return (s.king,tuple(s.men),0,x)
    def moves(s): return KN if s.g=='horse' else W
    def play(s,st,w):
        k,men,fl,x=st
        if fl: return None
        n=1
        if s.g=='cups': n=int(s.f[k]) if s.f[k].isdigit() else s.o['first']
        k2=(k[0]+w[0]*n,k[1]+w[1]*n); c=s.f.get(k2)
        if s.g!='river' and (c is None or c=='#'): return None
        if s.g=='hunt':
            if k2 in men: return None
            if c=='o': return (k2,men,1,x)
            m=list(men)
            for i in range(len(m)):
                dx,dy=k2[0]-m[i][0],k2[1]-m[i][1]
                if (dx,dy)==(0,0): continue
                t=(m[i][0]+sg(dx),m[i][1]) if abs(dx)>abs(dy) else (m[i][0],m[i][1]+sg(dy))
                if t not in m and s.f.get(t,'#') not in '#o': m[i]=t
            return (k2,tuple(m),2 if k2 in m else 0,x)
        if s.g=='push':
            m=list(men)
            if k2 in m:
                b=(k2[0]+w[0],k2[1]+w[1])
                if b in m or s.f.get(b)=='#': return None
                if b not in s.f:
                    return (k2,tuple(p for p in m if p!=k2),2,x)
                m[m.index(k2)]=b
            return (k2,tuple(sorted(m)),1 if all(s.f[p]=='o' for p in m) else 0,x)
        if s.g=='once':
            if x>>s.cells.index(k2)&1: return None
            x|=1<<s.cells.index(k)
            left=[i for i in range(len(s.cells)) if not x>>i&1]
            if len(left)==1: return (k2,men,1,x)
            stuck=not any((k2[0]+a,k2[1]+b) in s.f and not x>>s.cells.index((k2[0]+a,k2[1]+b))&1 for a,b in W)
            return (k2,men,2 if stuck else 0,x)
        if s.g=='watch':
            if k2 in men: return None
            x=(x+1)%4; seen=False
            for p,f in zip(men,s.face):
                d=[(0,-1),(1,0),(0,1),(-1,0)][(f+x)%4]
                for r in range(1,s.o['see']+1):
                    if (p[0]+d[0]*r,p[1]+d[1]*r)==k2: seen=True
            return (k2,men,2 if seen else (1 if c=='o' else 0),x)
        if s.g=='cups':
            if c=='o': return (k2,men,1,x)
            v=int(c) if c.isdigit() else s.o['first']
            dead=not any(s.f.get((k2[0]+a*v,k2[1]+b*v),'#')!='#' for a,b in W)
            return (k2,men,2 if dead else 0,x)
        if s.g=='ember':
            l,lit=x; l-=1
            if c=='h' and not lit>>s.hs.index(k2)&1:
                lit|=1<<s.hs.index(k2); l=s.o['lasts']
                if lit==(1<<len(s.hs))-1: return (k2,men,1,(l,lit))
            return (k2,men,2 if l==0 else 0,(l,lit))
        if s.g=='horse':
            l,lit=x; l-=1
            if c=='f': lit|=1<<s.hs.index(k2)
            if lit==(1<<len(s.hs))-1: return (k2,men,1,(l,lit))
            return (k2,men,2 if l==0 else 0,(l,lit))
        if s.g=='sleep': return (k2,men,2 if c=='x' else 1 if c=='o' else 0,x)
        if s.g=='river':
            if c is None: return None
            if c=='o': return (k2,men,1,x)
            dr=s.o['drift']
            if c in '~c' and k2 not in men: return (k2,men,2,x)
            d=dr[k2[1]+3]
            m=tuple(((p[0]+dr[p[1]+3]+3)%7-3,p[1]) for p in men)
            k3=(k2[0]+d,k2[1])
            if abs(k3[0])>3: return (k2,m,2,x)
            return (k3,m,0,x)
    def bfs(s,want=1,most=30):
        q=[(s.start(),[])];seen={q[0][0]};i=0;cnt={}
        sols=[]
        while i<len(q):
            st,w=q[i];i+=1
            if sols and len(w)>=len(sols[0]): break
            if len(w)>=most: continue
            for m in s.moves():
                t=s.play(st,m)
                if t is None: continue
                if t[2]==want: sols.append(w+[m]); continue
                if t[2]: continue
                if t not in seen: seen.add(t); q.append((t,w+[m]))
        return sols,len(seen)
def show(g):
    a,n=g.bfs(); b,_=g.bfs(2)
    print(g.g,'sol',len(a),a and len(a[0]),a[:1],'states',n,'lose',b and len(b[0]), b[:1])
T=dict(
fj=('hunt',['o.....o','..a.a..','a.#....','...@...','....#..','....a..','oa....o'],{}),
cl=('push',['..ooo..','.......','....c..','.#...#.','..c....','.......','...@...'],{}),
fe=('once',['       ','       ','  ..   ','....   ','.. ..  ','..  .  ','.@ ..  '],{}),
im=('watch',['...o...','.s.....','.......','.s.....','...e..w','..n....','...@...'],{'see':3}),
we=('cups',['3112222','3231231','3243323','432o321','2421232','2314332','@231223'],{'first':2,'most':12}),
fo=('ember',['.h...#.','.......','.#h.#..','...@...','...hh..','......#','.hh.##.'],{'lasts':5}),
st=('horse',['#f....#','.......','.f.....','...f...','.#.#...','f......','..#@...'],{'most':11}),
ca=('river',['ooooooo','c~~~~cc','cc~c~~~','~~cc~c~','~cc~c~~','c~cc~~~','...@...'],{'drift':[0,-1,1,-1,1,1,0]}))
for k,(a,b,c) in T.items():
    g=G(a,b,**c); print(k); show(g)
    for w in W:
        s=g.start()
        for i in range(7):
            t=g.play(s,w) if s and not s[2] else None
            if t is None: break
            s=t
        print('   straight',w,s[2],end='')
    print()
