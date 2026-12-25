import subprocess,re
g=lambda *a: subprocess.run(['git','-C','/home/user/RealmGDX',*a],capture_output=True,text=True).stdout
g('fetch','-q','origin','claude/cloud-hub'); X='origin/claude/cloud-hub'
t=g('show','26718368:tools/ci/run_godot_headless_ci.ps1'); i=t.index('$godotSuites'); b=t[i:]; b=b[:b.index('\n)')]
L=[m[1] for l in b.splitlines() if not l.strip().startswith('#') for m in [re.search(r'(test_\w+)\.gd',l)] if m]
fs=[f for f in g('ls-tree','--name-only',X,'docs/cloud/gate/').split() if re.search(r'RES_1225_.*(z-b9|z-b10)',f)]
ans=set(); claimed={}
for f in fs:
    r=g('show',X+':'+f); 
    for m in re.finditer(r'^\| *`?(test_\w+)[^|]*\|(.*)$',r,re.M):
        if re.search('pass|green|ok|fail|red|exit|rc',m[2],re.I): ans.add(m[1])
    for m in re.finditer(r'^- [`*]*(test_\w+)[^\n]*(rc|pass|exit)',r,re.M): ans.add(m[1])
    for x in re.findall(r'\btest_\w+',r): claimed.setdefault(x,set()).add(re.search(r'gt\d+',f)[0] if re.search(r'gt\d+',f) else f[-12:])
o=[(n+1,s) for n,s in enumerate(L) if s not in ans]
print(len(L),'core;',len(o),'without a row')
for a in range(0,len(L),190):
    q=[x for x in o if a<x[0]<=a+190]; print('places',a+1,'-',a+190,':',len(q)); print('  ',' '.join('%s%s'%(s,('('+','.join(sorted(claimed[s]))+')') if s in claimed else '') for n,s in q)[:2600])
