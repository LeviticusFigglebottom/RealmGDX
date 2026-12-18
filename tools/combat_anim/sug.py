from kit import *
def suggest(side,fist,fwd,pole=None,it=8):
    """up that lets the forearm leave the wrist straight toward the elbow the pole asks for."""
    spec=dict(fist=V(*fist),fwd=n(V(*fwd)))
    if pole is not None: spec['pole']=V(*pole)
    up=V(0,1,0)
    for _ in range(it):
        spec['up']=up; i=arm(side,spec,swing=False)
        f=n(i['elbow']-i['wrist']); z=spec['fwd']; up=n(f-z*np.dot(f,z))
    spec['up']=up; return spec
def fmt(spec):
    f=lambda v:'Vector3(%.2f, %.2f, %.2f)'%tuple(v)
    s='fist = %s, fwd = %s, up = %s'%(f(spec['fist']),f(spec['fwd']),f(spec['up']))
    if 'pole' in spec: s+=', pole = %s'%f(spec['pole'])
    return s
if __name__=='__main__':
    import ast
    for line in sys.stdin:
        line=line.strip()
        if not line or line[0]=='#': print(line); continue
        name,side,fist,fwd,*rest=line.split(';')
        pole=ast.literal_eval(rest[0]) if rest and rest[0].strip() else None
        sp=suggest(int(side),ast.literal_eval(fist),ast.literal_eval(fwd),pole)
        show(name,int(side),sp); print('   r = {'+fmt(sp)+'}')
