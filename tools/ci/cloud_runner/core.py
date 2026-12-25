import re,json,glob,os,datetime,subprocess,sys
H='/home/user/gt6/';W='/home/user/w/8e72c007/';C='8e72c0076422e33b3c63443fb05b1ee66e657712';R='1225_111441_z-b9-core_gt6'
s=open(W+'tools/ci/run_godot_headless_ci.ps1',encoding='utf-8-sig').read(); core=s[s.index('$godotSuites = @('):s.index('if ($Profile -eq "full")')]
L=[(m[1],m[2]) for l in core.split('\n') if not l.strip().startswith('#') for m in [re.search(r'@\{ Name = "([^"]+)"; Script = "res://([^"]+)"',l)] if m]
n=len(L);a,b=n*2//5,n*3//5;mid=(a+b)//2
print(n,'suites; third fifth',a+1,'to',b,'; mine',mid+1,'to',b,L[mid][0],L[b-1][0],'; GT5',a+1,'to',mid,L[a][0],L[mid-1][0])
mine=L[mid:b]
import collections
print('dupes',[k for k,v in collections.Counter(x[0] for x in L).items() if v>1]); print('name<>file',[x for x in mine if os.path.basename(x[1])!=x[0]+'.gd'][:9]); print('missing',[x for x in mine if not os.path.exists(W+'game/'+x[1])])
files=collections.defaultdict(list)
for d,_,fs in os.walk(W+'game'):
    if '/.godot' in d: continue
    for f in fs:
        if f.endswith('.gd'): files[f].append(d)
print('ambiguous',[(x[0],len(files[x[0]+'.gd'])) for x in mine if len(files[x[0]+'.gd'])!=1])
want={x[0] for x in mine};pk=collections.defaultdict(list);sc=collections.defaultdict(list)
for f in glob.glob('/home/user/hub/docs/cloud/gate/RES_122[2-5]*'):
    for l in open(f,errors='replace'):
        m=re.match(r'\| (\w+)[^|]*\|(.*)',l)
        if m and m[1] in want:
            for x in re.finditer(r'\| *(\d{1,4}) *\| *(\d{1,2}\.\d) *\|',l): sc[m[1]].append(int(x[1])); pk[m[1]].append(float(x[2]))
print('known peaks',len(pk),'of',len(mine)); json.dump({'mine':mine,'pk':{k:max(v) for k,v in pk.items()},'sc':{k:max(v) for k,v in sc.items()},'gt5':[L[a][0],L[mid-1][0]],'range':[a+1,mid,b]},open(H+'state/core.json','w'))
print('known seconds sum',sum(max(v) for v in sc.values()))
