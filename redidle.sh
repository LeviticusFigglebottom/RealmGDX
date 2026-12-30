#!/bin/bash
# redidle.sh <suite>: shows why, queues the repeat on the join's head and the same row on 86ae59887
cd /home/user/w; n=1230_idle_z-r29-full_gt3; f=res/$n/$1.log; grep -nE 'FAIL|^SCRIPT ERROR|not ok' $f | cut -c1-420 | head -${2:-10}; tail -2 $f | cut -c1-200
j=$(ls dead_idle/*__*_$1.json q/*_$1.json 2>/dev/null | head -1)
python3 - $1 $n <<'P'
import json,re,sys,os
s,n=sys.argv[1:]; S='/tmp/claude-0/-home-user-RealmGDX/79958e98-489d-545c-8620-989073c114ee/scratchpad'; W='/home/user/w/'
for l in open(S+'/full.txt'):
    m=re.match(r'(\S+)\s+(.+?)\s+((?:res://|-).*)$',l.rstrip())
    if m and m[2].strip()==s: rest=m[3]
f=rest.split()[0]
for t,wt in(('again','core'),('on_86ae5988','r86')):
    p=W+wt+'/game/'+f[6:]
    if not os.path.exists(p): print('no such test on',wt); continue
    fps=''
    for h in open(p,errors='replace').read().split('\n')[:80]:
        m=re.search(r'--fixed-fps +(\d+)',h)
        if h.startswith('##') and os.path.basename(p) in h and m: fps=f'--fixed-fps {m[1]} '; break
    pk=json.load(open(W+f'res/{n}/{s}.json'))['peak']
    json.dump(dict(req=n,name=f'{s}.{t}',wt=W+wt,cmd=f'exec $G --headless {fps}--path game --script {rest}',guard=2700,mem=round(max(pk+.4,1.5),1)),open(f'{W}q/004_{n}__{s}.{t}.json','w'))
P
grep -h "^| $1 " hub/docs/cloud/gate/RES_*.md | tail -4 | cut -c1-120
