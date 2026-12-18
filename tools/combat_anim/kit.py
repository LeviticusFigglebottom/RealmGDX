# Python port of RigPoseKit.arm (body-space maths only), for offline pose drawing.
import numpy as np, math, re, sys
V=lambda *a: np.array(a,float)
def n(v):
    l=np.linalg.norm(v); return v/l if l>1e-12 else v
BOARD_SH=V(5.5,6,0.5); TO_BODY=V(0.74,0.80,1.22); SH=V(3.85,4.75,0.3); UPPER=4.4; LOWER=3.9; FIST=1.17
MAXP=1.4; WF=72.0; WS=31.0; ELBOW_IN=0.4; FALL=0.16
TB=(V(-5.1,-1.0,-3.0),V(10.2,7.7,6.8)); FB=(V(-2.6,5.6,0.0),V(5.2,6.0,9.0))
def to_body(p):
    d=BOARD_SH[1]-p[1]
    return V(p[0]*TO_BODY[0], SH[1]-d*TO_BODY[1]-FALL*max(d,0)**2, p[2]*TO_BODY[2])
def rot(v,ax,a):
    ax=n(ax); return v*math.cos(a)+np.cross(ax,v)*math.sin(a)+ax*np.dot(ax,v)*(1-math.cos(a))
def inbox(b,p):
    c=b[0]+b[1]/2; h=b[1]/2; q=p-c; d=h-np.abs(q)
    return float(d.min()) if (d>0).all() else 0.0
def arm_depth(sh,w,e):
    worst=0
    for k in range(7):
        t=k/6
        p=sh+(e-sh)*t if k<4 else e+(w-e)*((t-0.5)*2)
        if np.linalg.norm(p-sh)<2.5: continue
        worst=max(worst,inbox(TB,p))
    return worst
def before_face(e,w):
    return max(inbox(FB,e+(w-e)*k/5) for k in range(6))
def medial(e,lat):
    if e[2]>TB[0][2]+TB[1][2] or e[1]>TB[0][1]+TB[1][1]: return 0.0
    return max(0.0,lat-abs(e[0]))
def wex(hand,f):
    fy=np.dot(f,hand[1]); fold=math.degrees(math.atan2(abs(np.dot(f,hand[0])),fy)); side=math.degrees(math.atan2(abs(np.dot(f,hand[2])),fy))
    return max(fold/WF,side/WS)-1.0, fold, side
def arm(side,spec,swing=True):
    roll=spec.get('shoulder',V(0,0,0)); s0=V(SH[0]*side,SH[1],SH[2])+roll
    has='fist' in spec
    if has:
        z=n(spec['fwd']); up=spec.get('up',V(0,1,0)); y=n(up-z*np.dot(up,z)); hand=(np.cross(y,z),y*0.96638998-z*0.25708055,z*0.96638998+y*0.25708055)
        wrist=to_body(spec['fist'])+hand[1]*FIST
    else:
        wrist=to_body(spec['wrist']); hand=None
    to=wrist-s0; total=UPPER+LOWER; ex=np.linalg.norm(to)-total*0.985
    shift=n(to)*min(ex,MAXP) if ex>0 else V(0,0,0)
    sh=s0+shift; to=wrist-sh; miss=max(0,np.linalg.norm(to)-total)
    d=min(max(np.linalg.norm(to),0.05),total-0.001)
    a=math.acos(max(-1,min(1,(UPPER**2+d*d-LOWER**2)/(2*UPPER*d))))
    dr=n(to); pole=spec.get('pole',V(0.6*side,-0.6,-0.5)); sa=n(np.cross(dr,pole))
    info={'phi':0.0}
    if has and swing:
        radial=n(np.cross(sa,dr)); ro=UPPER*math.sin(a); along=UPPER*math.cos(a)-d; ortho=np.cross(dr,radial)
        E=lambda phi: wrist+dr*along+(radial*math.cos(phi)+ortho*math.sin(phi))*ro
        e0=E(0)
        if wex(hand,(e0-wrist)/LOWER)[0]>0:
            room=max(arm_depth(sh,wrist,e0),0); lat=abs(e0[0])-ELBOW_IN; face=before_face(e0,wrist)
            ok=lambda e: wex(hand,(e-wrist)/LOWER)[0]<=0 and arm_depth(sh,wrist,e)<=room and medial(e,lat)<=0 and before_face(e,wrist)<=face
            best=(1e9,0); allowed=(1e9,0)
            for i in range(72):
                phi=(i-36)*math.pi/36; e=E(phi)
                c=wex(hand,(e-wrist)/LOWER)[0]+max(0,arm_depth(sh,wrist,e)-room)+medial(e,lat)+max(0,before_face(e,wrist)-face)
                if c<best[0]: best=(c,phi)
                if c<=0 and abs(phi)<allowed[0]: allowed=(abs(phi),phi)
            phi=best[1]
            if allowed[0]<1e9:
                lo=allowed[1]; hi=lo-math.copysign(math.pi/36,lo) if lo!=0 else lo
                for k in range(6):
                    mid=(lo+hi)/2
                    if ok(E(mid)): lo=mid
                    else: hi=mid
                phi=lo
            info['phi']=math.degrees(phi); info['cost']=best[0]
            sa=n(np.cross(dr,radial*math.cos(phi)+ortho*math.sin(phi)))
    ud=rot(dr,sa,a); elbow=sh+ud*UPPER
    info.update(sh=sh,elbow=elbow,wrist=wrist,miss=miss,depth=arm_depth(sh,wrist,elbow),face=before_face(elbow,wrist))
    # elbow fold: angle between upper arm and forearm (180 = straight)
    info['elbow_deg']=math.degrees(math.acos(max(-1,min(1,np.dot(n(sh-elbow),n(wrist-elbow))))))
    if has:
        info['wex'],info['fold'],info['side']=wex(hand,(elbow-wrist)/LOWER)
        info['fist']=to_body(spec['fist'])
    return info
def canon_fill(side,s):
    s=dict(s)
    if 'fist' in s:
        z=n(s['fwd']); up=s.get('up',V(0,1,0)); s['fwd']=z; s['up']=n(up-z*np.dot(up,z))
    s.setdefault('pole',V(0.6*side,-0.6,-0.5)); s.setdefault('shoulder',V(0,0,0)); return s
def slerp(a,b,t):
    a=n(a); b=n(b); d=max(-1,min(1,np.dot(a,b)))
    if d>0.9995: return b
    w=math.acos(d); return (a*math.sin((1-t)*w)+b*math.sin(t*w))/math.sin(w)
def mix(side,a,b,t):
    a=canon_fill(side,a); b=canon_fill(side,b)
    return dict(fist=a['fist']+(b['fist']-a['fist'])*t, fwd=slerp(a['fwd'],b['fwd'],t), up=slerp(a['up'],b['up'],t), pole=a['pole']+(b['pole']-a['pole'])*t, shoulder=a['shoulder']+(b['shoulder']-a['shoulder'])*t)
# ---- read the stances file
def load(path):
    src=open(path).read()
    consts={}
    def parse(body):
        d={}
        for m in re.finditer(r'(\w+) = (Vector3\(([^)]*)\)|\{[^{}]*\}|_\w+|[-\d.]+)',body):
            k,v=m.group(1),m.group(2)
            if v.startswith('Vector3'): d[k]=V(*[float(x) for x in m.group(3).split(',')])
            elif v.startswith('{'): d[k]=parse(v[1:-1])
            elif v.startswith('_'): d[k]=consts.get(v)
            else: d[k]=float(v)
        return d
    for m in re.finditer(r'^const (_\w+) := (.*)$',src,re.M):
        v=m.group(2)
        if v.startswith('Vector3'): consts[m.group(1)]=V(*[float(x) for x in re.search(r'\(([^)]*)\)',v).group(1).split(',')])
        elif v.startswith('{'): consts[m.group(1)]=parse(v[1:v.rindex('}')])
    keys={}
    for m in re.finditer(r'&"(\w+)": \{((?:[^{}]|\{[^{}]*\})*)\}',src):
        keys[m.group(1)]=parse(m.group(2))
    st={}
    for m in re.finditer(r'^\t&"(\w+)": \{\n(.*?)^\t\},',src,re.M|re.S):
        d={}
        for k in ('rest','ready','block'):
            mm=re.search(r'^\t\t'+k+r' = \{((?:[^{}]|\{[^{}]*\})*)\}',m.group(2),re.M)
            if mm: d[k]=parse(mm.group(1))
        st[m.group(1)]=d
    return keys,st,consts
def show(name,side,spec,**kw):
    i=arm(side,spec,**kw); f=lambda v:'(%.1f,%.1f,%.1f)'%tuple(v)
    s='%-26s %s el %s wr %s phi %+4.0f depth %.2f face %.2f elbow %3.0f miss %.1f'%(name,'R' if side<0 else 'L',f(i['elbow']),f(i['wrist']),i['phi'],i['depth'],i['face'],i['elbow_deg'],i['miss'])
    if 'wex' in i: s+=' fold %3.0f side %3.0f'%(i['fold'],i['side'])
    print(s); return i
if __name__=='__main__':
    keys,st,consts=load(sys.argv[1])
    pat=sys.argv[2] if len(sys.argv)>2 else ''
    for k,v in keys.items():
        if not re.search(pat,k): continue
        for nm,sd in (('r',-1),('l',1)):
            if isinstance(v.get(nm),dict): show(k,sd,v[nm])
