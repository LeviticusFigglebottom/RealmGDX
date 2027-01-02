import os,re,glob,subprocess
G='/home/user/w/hub/docs/cloud/gate/'; W='/home/user/w/w11/game'
S='070e4a28'
have=set()
# every suite named on any page that has to do with SK's join of today (any sha of cloud-sk-after) or the idle sweeps
for f in glob.glob(G+'RES_0101_*')+glob.glob(G+'RES_idle_0101*'):
    t=open(f,errors='replace').read()
    if 'sk-after' in f or 'idle' in f and 'sk-after' in t: have|=set(re.findall(r'\btest_[A-Za-z0-9_]+',t))
allz={}
for d,_,fs in os.walk(W):
    if '/.godot' in d: continue
    for x in fs:
        if x.startswith('test_') and x.endswith('.gd') and 'probe' not in x and 'mended' not in x: allz[x[:-3]]=os.path.join(d,x)
runs={n for n,p in allz.items() if re.search(r'^extends (SceneTree|MainLoop|")',open(p,errors='replace').read(),re.M)}
reg=open('/home/user/w/w11/tools/ci/run_godot_headless_ci.ps1',errors='replace').read()
listed={n for n in runs if n in reg}
left=sorted(listed-have)
print(len(allz),len(runs),'listed in CI',len(listed),'named on sk pages',len(have),'left',len(left))
open('/home/user/gt8/sweep.txt','w').write('\n'.join(left))
print(' '.join(left[:400])[:6000])
