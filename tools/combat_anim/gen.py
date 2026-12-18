from scan import *
P='../../game/rig/rig_stances.gd'
keys,st,consts=load(P)
POLES=[None,(-0.6,-0.6,-0.5),(-1,-0.5,0),(-0.8,-0.5,-0.3),(-0.7,-0.7,0.2),(-0.3,-0.9,-0.3),(-1,-0.1,-0.2),(-0.6,-0.2,-0.8)]
def bad(i):
    e=i['elbow']
    high_front = max(0.0, min(e[1]-3.6, e[2]-2.0, 3.0-abs(e[0]))) if (e[1]>3.6 and e[2]>2.0 and abs(e[0])<3.0) else 0.0   # elbow up before the chest and chin
    return max(i.get('wex',0),0)*3 + high_front + true_depth(i) + abs(i['phi'])/90.0
def best(spec):
    cur=arm(-1,spec); out=(bad(cur),spec,cur)
    for pole in POLES:
        pl=pole if pole is not None else (tuple(spec['pole']) if 'pole' in spec else None)
        sp=suggest(-1,tuple(spec['fist']),tuple(spec['fwd']),pl)
        if 'shoulder' in spec: sp['shoulder']=spec['shoulder']
        i=arm(-1,sp); b=bad(i)
        if b<out[0]-0.05: out=(b,sp,i)
    return cur,out
if __name__=='__main__':
    pat=sys.argv[1]; apply=len(sys.argv)>2 and sys.argv[2]=='apply'
    src=open(P,newline='').read(); nrep=0
    for k,v in keys.items():
        if not re.search(pat,k) or not isinstance(v.get('r'),dict) or 'fist' not in v['r']: continue
        cur,(b,sp,i)=best(v['r'])
        if sp is v['r']: print('%-22s keep   phi %+4.0f wex %+.2f elbow %3.0f el %s'%(k,cur['phi'],cur['wex'],cur['elbow_deg'],np.round(cur['elbow'],1))); continue
        print('%-22s phi %+4.0f wex %+.2f el %s  ->  phi %+4.0f wex %+.2f elbow %3.0f el %s roll %3.0f'%(k,cur['phi'],cur['wex'],np.round(cur['elbow'],1),i['phi'],i['wex'],i['elbow_deg'],np.round(i['elbow'],1),
            math.degrees(math.acos(max(-1,min(1,np.dot(n(v['r']['up']-n(v['r']['fwd'])*np.dot(v['r']['up'],n(v['r']['fwd']))),sp['up'])))))))
        if apply:
            m=re.search(r'(&"%s": \{(?:[^{}]|\{[^{}]*\})*?\br = \{)([^{}]*)(\})'%k,src)
            body=m.group(2)
            f3=lambda v:'Vector3(%.2f, %.2f, %.2f)'%tuple(v)
            nb=re.sub(r'up = Vector3\([^)]*\)','up = '+f3(sp['up']),body)
            if 'pole' in sp:
                nb=re.sub(r', pole = Vector3\([^)]*\)','',nb)+', pole = '+f3(sp['pole'])
            src=src[:m.start(2)]+nb+src[m.end(2):]; nrep+=1
    if apply:
        open(P,'w',newline='').write(src); print('applied',nrep)
