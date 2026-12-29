#!/bin/bash
# red.sh <row name>: shows why, queues the repeat and the same row on 86ae59887
cd /home/user/w; n=1229_222413_lead-core_gt3; f=res/$n/$1.log; grep -nE '^(CHECK |  )?FAIL|\[FAIL\]|^SCRIPT ERROR|not ok|FAILED' -A1 $f | cut -c1-420 | head -${2:-12}; tail -2 $f | cut -c1-200
j=$(grep -l "\"name\": \"$1\"" part1_done/*.json 2>/dev/null | head -1)
python3 - "$1" <<'P'
import json,sys,glob,re,os
W='/home/user/w/'; n='1229_222413_lead-core_gt3'; a=sys.argv[1]
rows=[l for l in open(W+'core.list') if re.search(r'\s'+re.escape(a)+r'\s',l)]; rest=rows[0].split()[-1]
for t,wt in(('again','core'),('on_86ae5988','r86')):
    p=W+wt+'/game/'+rest.replace('res://','')
    if not os.path.exists(p): print('no such test on',wt); continue
    fps=''
    for h in open(p,errors='replace').read().split('\n')[:80]:
        m=re.search(r'--fixed-fps +(\d+)',h)
        if h.startswith('##') and os.path.basename(p) in h and m: fps=f'--fixed-fps {m[1]} '; break
    pk=json.load(open(W+'core_peaks.json')).get(os.path.basename(rest)[:-3],3.4)
    json.dump(dict(req=n,name=f'{a}.{t}',wt=W+wt,cmd=f'exec $G --headless {fps}--path game --script {rest}',guard=2700,mem=round(max(pk+.4,1),1)),open(f'{W}q/001_{n}__{a}.{t}.json','w'))
P
