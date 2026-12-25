from gen import *
import sys
VEC=r'Vector3\(([^)]*)\)'
LIT=re.compile(r'(?P<pre>\b(?P<tag>r|l|blade_r|staff_r|bow_l) = |const _(?P<c>[RL])_(?P<cn>\w+) := )\{fist = '+VEC+r', fwd = '+VEC+r', up = '+VEC+r'(?P<rest>[^{}]*)\}')
def v3(s): return V(*[float(x) for x in s.split(',')])
f3=lambda v:'Vector3(%.2f, %.2f, %.2f)'%tuple(v)
def run(mode,apply):
    src=open(P,newline='').read(); out=[]; last=0; nrep=0
    for m in LIT.finditer(src):
        line_start=src.rfind('\n',0,m.start())+1; line=src[line_start:src.find('\n',m.start())]
        # the key this literal belongs to: the nearest &"name" or stance kind before it
        km=list(re.finditer(r'&"(\w+)": \{|^\t\t(rest|rest_low|ready|block) = |^const (\w+) :=',src[:m.end()],re.M))[-1]
        name=km.group(1) or km.group(2) or km.group(3)
        stm=list(re.finditer(r'^\t&"(\w+)": \{$',src[:m.start()],re.M))
        if km.group(2): name=stm[-1].group(1)+'/'+name
        side=-1 if (m.group('tag') in ('r','blade_r','staff_r') or m.group('c')=='R') else 1
        rest=m.group('rest')
        is_key=bool(re.search(r'_(wind|mid|end|hit)$',name))
        part=name.rsplit('_',1)[-1] if is_key else 'stance'
        if side>0 or 'out =' in rest or name in ('RIDE','BOW_DRAWN','BOW_NOCK','BOW_LOOSED') or m.group('cn') in ('STAFF','POLE_LOW') or 'bow_draw' in name or 'staff_channel' in name: continue
        if part not in mode: continue
        spec=dict(fist=v3(m.group(5)),fwd=v3(m.group(6)),up=v3(m.group(7)))
        pm=re.search(r'pole = '+VEC,rest); sm=re.search(r'shoulder = '+VEC,rest)
        if pm: spec['pole']=v3(pm.group(1))
        if sm: spec['shoulder']=v3(sm.group(1))
        cur,(b,sp,i)=best(spec)
        tagn=(name+(' const' if m.group('c') else ''))[:30]
        if sp is spec or i['wex']>max(cur['wex'],0)+0.05:
            print('%-30s keep  phi %+4.0f wex %+.2f elbow %3.0f el %s'%(tagn,cur['phi'],cur['wex'],cur['elbow_deg'],np.round(cur['elbow'],1))); continue
        print('%-30s phi %+4.0f wex %+.2f el %s -> phi %+4.0f wex %+.2f elbow %3.0f el %s'%(tagn,cur['phi'],cur['wex'],np.round(cur['elbow'],1),i['phi'],i['wex'],i['elbow_deg'],np.round(i['elbow'],1)))
        new='{fist = Vector3(%s), fwd = Vector3(%s), up = %s'%(m.group(5),m.group(6),f3(sp['up']))
        r2=re.sub(r', pole = '+VEC,'',rest)
        if 'pole' in sp: r2+=', pole = '+f3(sp['pole'])
        out.append(src[last:m.start()]+m.group('pre')+new+r2+'}'); last=m.end(); nrep+=1
    if apply:
        open(P,'w',newline='').write(''.join(out)+src[last:]); print('applied',nrep)
run(sys.argv[1].split(','),len(sys.argv)>2 and sys.argv[2]=='apply')
