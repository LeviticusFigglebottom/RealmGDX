# looks.py PLAN.json : PH_LOOK for nine frames of a town (eight at eye height, one from the hill)
import json,sys,math
o=json.load(open(sys.argv[1])); C=o['pos']; B=o['buildings']; Q=o['town_quarters']; L=o['land']; R,st=L['r'],L['step']; H=[[c[0] for c in r] for r in L['rows']]
def gh(p):
    j=int(round((p[1]-C[1]+R)/st)); i=int(round((p[0]-C[0]+R)/st)); return H[max(0,min(j,len(H)-1))][max(0,min(i,len(H[0])-1))]
d=math.dist
def inb(p,m=0.7):
    for b in B:
        r=b['ring']; s=[(r[(i+1)%4][0]-r[i][0])*(p[1]-r[i][1])-(r[(i+1)%4][1]-r[i][1])*(p[0]-r[i][0]) for i in range(4)]
        if all(x>=0 for x in s) or all(x<=0 for x in s): return True
        for i in range(4):
            a,c=r[i],r[(i+1)%4]; l=d(a,c) or 1; t=max(0,min(1,((p[0]-a[0])*(c[0]-a[0])+(p[1]-a[1])*(c[1]-a[1]))/l/l))
            if d(p,(a[0]+(c[0]-a[0])*t,a[1]+(c[1]-a[1])*t))<m: return True
    return False
def mid(q): p=q['poly'] or [[q['rect'][0],q['rect'][1]],[q['rect'][0]+q['rect'][2],q['rect'][1]+q['rect'][3]]]; return [sum(a[0] for a in p)/len(p),sum(a[1] for a in p)/len(p)]
def along(pts,s):
    for a,c in zip(pts,pts[1:]):
        l=d(a,c)
        if s<=l and l>0: return [a[0]+(c[0]-a[0])*s/l,a[1]+(c[1]-a[1])*s/l]
        s-=l
    return pts[-1]
def plen(p): return sum(d(a,c) for a,c in zip(p,p[1:]))
def s_of(pts,g):
    best=(1e9,0); s=0
    while s<plen(pts): p=along(pts,s); best=min(best,(d(p,g),s)); s+=1
    return best
gates=[w for w in o['walls'] if w['gate'] and w['side']=='gate']; out=[]
ways=[s for s in o['streets'] if s.get('real')]
sub=[b for b in B if b.get('district')=='outside']
def near(g): return sum(1 for b in sub if d(mid({'poly':b['ring']}),g['pos'])<110)
gates.sort(key=lambda g:-near(g))
V=[]
def add(n,a,t,up=1.7,look=2.0): V.append((n,a,t,up,look))
road=[(w['points'] if isinstance(w,dict) else w[-1] if isinstance(w[-1],list) and isinstance(w[-1][0],list) else (w[0] if isinstance(w[0],list) and isinstance(w[0][0],list) else w)) for w in o['ways']]
for gi,g in enumerate(gates[:1]):
    for pts in sorted(road,key=lambda p:s_of(p,g['pos'])[0])[:1]:
        e,s=s_of(pts,g['pos']); sg=1 if d(along(pts,min(s+10,plen(pts))),C)>d(along(pts,max(s-10,0)),C) else -1
        A=along(pts,max(0,min(plen(pts),s+sg*85))); T=along(pts,max(0,s+sg*45)); add('1_suburb',A,T if d(A,T)>20 else g['pos'],1.7,2.5)
        add('2_gate',along(pts,max(0,s+sg*26)),g['pos'],1.7,4)
        add('3_great_way',along(pts,max(0,s-sg*14)),along(pts,max(0,s-sg*45)),1.7,4)
m=next(q for q in Q if q['kind']=='market'); r=m['rect']; mm=[r[0]+r[2]/2,r[1]+r[3]/2]
cand=[[r[0]+2+i*(r[2]-4)/12,r[1]+2+j*(r[3]-4)/8] for i in range(13) for j in range(9)]
cas=next((q for q in Q if q['kind']=='castle'),None); far=mid(cas) if cas else mm
cand=[c for c in cand if not inb(c,1.5)]
P=max(cand,key=lambda c:d(c,far)); add('4_market',P,[(mm[0]*2+far[0])/3,(mm[1]*2+far[1])/3],1.7,4)
for n,k in (('5_landing','landing'),('6_crafts','craft'),('7_old_town','old_core')):
    q=next((q for q in Q if q['kind']==k),None)
    if not q: continue
    c=mid(q)
    if k=='landing' and q.get('jetty'):
        jt=q['jetty']; dv=jt['dir']; hl=jt['half_len']; R0=[jt['pos'][0]-dv[0]*(hl+3),jt['pos'][1]-dv[1]*(hl+3)]; s1=1 if d([R0[0]-dv[1]*9,R0[1]+dv[0]*9],c)<d([R0[0]+dv[1]*9,R0[1]-dv[0]*9],c) else -1; P=[R0[0]-dv[1]*9*s1,R0[1]+dv[0]*9*s1]; add(n,P,jt['pos'],1.7,1.0); add('5b_from_the_jetty',[jt['pos'][0]+dv[0]*(hl-0.8),jt['pos'][1]+dv[1]*(hl-0.8)],c,1.7+jt['deck_y']-gh([jt['pos'][0]+dv[0]*(hl-0.8),jt['pos'][1]+dv[1]*(hl-0.8)]),3.0); continue
    P=max([[p[0]*.86+c[0]*.14,p[1]*.86+c[1]*.14] for p in q['poly']],key=lambda p:(not inb(p),d(p,c))); add(n,P,c,1.7,3)
cp0=next((c for c in o['compounds'] if c['id'] in('seat','castle') and c.get('mound')),None)
if cp0:
    mo=cp0['mound']; w0=mo['ways'][0]; r0=cp0['rect']; ce=[r0[0]+r0[2]/2,r0[1]+r0[3]/2]
    add('6_castle',[w0[0][0]+w0[1][0]*(mo['way']+9),w0[0][1]+w0[1][1]*(mo['way']+9)],ce,1.7,9)
    add('6b_ward',[w0[0][0]-w0[1][0]*3,w0[0][1]-w0[1][1]*3],ce,1.7,6)
W=[mid({'poly':b['ring']}) for b in B if b['role'] in ('work','inn')]
cp=[c['pos'] for c in o['centre_pieces']]
def area(g): return d(g[1],g[2])*d(g[0],g[1])
gs=[g['poly'] for g in o['town_gardens']]
gs=[g for g in gs if all(d(mid({'poly':g}),w)>13 for w in W) and all(d(mid({'poly':g}),c)>9 for c in cp)] or gs
g=max(gs,key=area); c=mid({'poly':g})
P=max(([c[0]+math.cos(t/12*math.pi)*7.5,c[1]+math.sin(t/12*math.pi)*7.5] for t in range(24)),key=lambda p:(not inb(p,1.2),min(d(p,mid({'poly':b['ring']})) for b in B)))
add('8_garden',P,c,1.8,1.2)
def ends(w):
    dv=w['dir']; h=3.7 if w['gate'] else 4.0*w['sx']; return [[w['pos'][0]+dv[1]*h*k,w['pos'][1]-dv[0]*h*k] for k in(-1,1)]
run=[w for w in o['walls'] if w['side'] in('run','gate')]
bestw=None
for w in run:
    if w['gate']: continue
    for k,e in enumerate(ends(w)):
        ot=ends(w)[1-k]; nb=min((d(e,f),f) for v in run if v is not w and not any(d(f2,ot)<.35 for f2 in ends(v)) for f in ends(v))
        if 3<nb[0]<9 and (not bestw or nb[0]>bestw[0]): bestw=(nb[0],e,nb[1])
if bestw:
    mw=[(bestw[1][0]+bestw[2][0])/2,(bestw[1][1]+bestw[2][1])/2]
    pts=min(road,key=lambda p:s_of(p,mw)[0]); e0,s0=s_of(pts,mw); A=max((along(pts,max(0,min(plen(pts),s0+k))) for k in(-24,24)),key=lambda p:d(p,C)); add('10_wall_way',A,mw,1.7,3)
y=o.get('yard')
if y:
    P=max(([y['pos'][0]+math.cos(t/12*math.pi)*9,y['pos'][1]+math.sin(t/12*math.pi)*9] for t in range(24)),key=lambda p:(not inb(p,1.2),min(d(p,mid({'poly':b['ring']})) for b in B))); add('11_drill',P,y['pos'],1.7,1.5)
L0=gh(C)
far=max(d(p,C) for b in B for p in b['ring'])
pp=[along(p,k) for p in road for k in range(0,int(plen(p)),4)]
cand2=[p for p in pp if far+45<d(p,C)<min(R-4,far+170)] or [[C[0]+math.cos(t/18*math.pi)*(far+60),C[1]+math.sin(t/18*math.pi)*(far+60)] for t in range(36)]
h=max(cand2,key=lambda p:(gh(p)-L0)/d(p,C))
add('9_hill',h,C,1.7,6)
add('9b_hill_high',h,C,9.0,6)
print(';'.join('%s:%.1f,%.1f,%.1f,%.1f,%.1f,%.1f'%(n,a[0],a[1],t[0],t[1],u,l) for n,a,t,u,l in V))
for n,a,t,u,l in V: print('#',n,'in a house' if inb(a,0.3) else '',round(gh(a),1),round(gh(t),1),round(d(a,t)),file=sys.stderr)
