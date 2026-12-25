from sug import *
DT=(V(-4.1,0.0,-2.0),V(8.2,5.7,4.8))   # the drawn torso (TORSO_BOX less a voxel all round)
def true_depth(i):
    sh,e,w=i['sh'],i['elbow'],i['wrist']; worst=0
    for k in range(21):
        t=k/20
        for p in (sh+(e-sh)*t, e+(w-e)*t):
            if np.linalg.norm(p-sh)<2.5: continue
            worst=max(worst,inbox(DT,p))
    return worst
def blend(side,a,b,steps=10):
    """worst over the blend a->b: (true depth, face, min elbow, max wrist excess)"""
    out=[0,0,180,-1]
    for s in range(steps+1):
        i=arm(side,mix(side,a,b,s/steps))
        out[0]=max(out[0],true_depth(i)); out[1]=max(out[1],i['face']); out[2]=min(out[2],i['elbow_deg']); out[3]=max(out[3],i.get('wex',-1))
    return 'depth %.2f face %.2f min-elbow %3.0f wex %+.2f'%tuple(out)
if __name__=='__main__':
    keys,st,consts=load(sys.argv[1]); pat=sys.argv[2]
    for k,v in keys.items():
        if not re.search(pat,k) or not isinstance(v.get('r'),dict) or 'fist' not in v['r']: continue
        i=show(k,-1,v['r']); print('   true depth %.2f'%true_depth(i))
        sp=suggest(-1,v['r']['fist'],v['r']['fwd'],v['r'].get('pole'))
        j=show('  -> natural',-1,sp); print('   true depth %.2f   %s'%(true_depth(j),fmt(sp)))
