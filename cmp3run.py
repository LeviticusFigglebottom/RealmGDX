import re,os,collections
R='/home/user/w/res/1229_190751_worldgen_gt3/'
def rd(t,s,r):
    R='/home/user/w/res/1229_190751_worldgen_gt3/' if t=='A' else '/home/user/w/res/1229_203456_worldgen_gt3/'
    p=f'{R}country_sums_{t}_s{s}_r{r}.json'
    if not os.path.exists(p): return None
    d={}
    for l in open(f'{R}country_sums_{t}_s{s}_r{r}.log',errors='replace'):
        if l.startswith('SUM'):
            b=l[3:].strip(); k,v=b.rsplit(' ',1); d[k]=v
    return d
names=[]
for s in(1,6):
    for r in(0,1,2):
        a,b=rd('A',s,r),rd('B',s,r)
        if a is None or b is None: print(f's{s} r{r}: not complete'); continue
        diff=[k for k in a if k in b and a[k]!=b[k]]; new=[k for k in b if k not in a and k.rsplit('.',1)[1] in('shape','own_houses')]; oa=[k for k in a if k not in b]; ob=[k for k in b if k not in a and k not in new]
        c=collections.Counter(re.sub(r'-?\d+','#',k.split(' ',2)[2]) if k.count(' ')>1 else k for k in diff+oa+ob)
        print(f's{s} r{r}: A {len(a)}, B {len(b)} sums; differ {len(diff)}, only A {len(oa)}, only B {len(ob)} beside {len(new)} shape/own_houses', dict(c.most_common(40)))
        names+= [f'differs  {k}' for k in diff]+[f'only A   {k}' for k in oa]+[f'only B   {k}' for k in ob]
print(len(names),'names; first 40:'); print('\n'.join(names[:40]))
b1,b6=rd('B',1,2),rd('B',6,2)
if b1 and b6:
    x={k.split(' ',2)[2]:v for k,v in b1.items()}; y={k.split(' ',2)[2]:v for k,v in b6.items()}
    print('proof s1 r2 against s6 r2 on B: common',len(set(x)&set(y)),'differ',sum(x[k]!=y[k] for k in set(x)&set(y)),'one side only',len(set(x)^set(y)))
