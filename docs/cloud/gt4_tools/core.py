#!/usr/bin/env python3
"""core.py: queue part 2 of 6 of the core list for REQ 1229_222413_lead-core on 6cde8006."""
import json,re,subprocess,glob,collections
W='/home/user/w/';T='6cde8006';Q='1229_222413_lead-core_gt4'
rows=[l.rstrip('\n') for l in open(W+'core.list')][:1093]
P=collections.defaultdict(float)
for f in glob.glob(W+'hub/docs/cloud/gate/RES_*.md'):
    for l in open(f,errors='replace'):
        m=re.match(r'\|\s*(test_\w+)',l)
        if m:
            for c in l.split('|')[2:]:
                if re.fullmatch(r'\s*\d{1,2}\.\d\s*',c) and float(c)<12: P[m[1]]=max(P[m[1]],float(c))
for r in map(json.loads,open(W+'results.jsonl')): P[r['suite']]=max(P[r['suite']],r['peak'])
files=subprocess.run(['git','-C',W+T,'ls-files','game'],capture_output=True,text=True).stdout.split()
n=collections.Counter(x.rsplit('/',1)[1][:-3] for x in files if x.endswith('.gd'))
out=[];odd=[];sizes=collections.Counter()
for i,l in enumerate(rows,1):
    if i%6!=2: continue
    k=l.split()
    if k[0]=='PY': out.append(('PY',i,l)); continue
    name,path=k[1],k[2]; stem=path.rsplit('/',1)[1][:-3]
    head=''.join([x for x in open(W+T+'/game/'+path[6:],errors='replace').readlines()[:80] if x.startswith('##') and stem+'.gd' in x])
    m=re.search(r'--fixed-fps +(\d+)',head); mine=re.search(r'^\s*##?.*--fixed-fps[ =](\d+)',''.join(open(W+T+'/game/'+path[6:],errors='replace').readlines()[:70]),re.M)
    if bool(m)!=bool(mine): odd.append((name,m and m[1],mine and mine[1]))
    if n[stem]!=1: odd.append((name,'files',n[stem]))
    if len(k)>3 : odd.append((name,'args',k[3:]))
    mem=round(P[stem]+0.4,1) if P.get(stem,0)>0.4 else 4.7; sizes[int(mem)]+=1
    out.append(('GD',i,name,stem,mem,m and m[1],k[3:]))
print(len(out),'rows; memory',dict(sizes)); print('odd',odd)
if __import__('sys').argv[1:]==['go']:
    json.dump(dict(name=Q,branch='claude/cloud-z-r29',tree=T),open(W+f'req/{Q}.json','w'))
    with open(W+'jobs.jsonl','a') as f:
        for x in out:
            if x[0]=='GD':
                j=dict(req=Q,tree=T,suite=x[3],label=f'row {x[1]}: {x[2]}',prio=0.5+x[1]/1e5,mem=x[4],limit=3600)
                if x[5]: j['fps']=x[5]
                if x[6]: j['args']=x[6]
                f.write(json.dumps(j)+'\n')
