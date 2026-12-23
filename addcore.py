#!/usr/bin/env python3
"""addcore.py prio req wt donefile... : queue the core list minus the names passed in the done files"""
import sys,json,subprocess,re
prio,req,wt=sys.argv[1:4]; done=set()
for f in sys.argv[4:]:
    for l in open(f):
        m=re.match(r'\| ([^|]+?)(?:, run 2)? \| PASS',l)
        if m: done.add(m[1].strip())
sys.path.insert(0,'/home/user/w')
o=subprocess.run(['bash','tools/ci/run_godot_headless_ci.sh','--list'],cwd=wt,capture_output=True,text=True).stdout
n=0
for l in o.splitlines():
    m=re.match(r'(PY|GODOT\S*)\s+(.+?)(?:\s{2,}|\s+(?=res://))(\S.*)$',l)
    if not m: print('??',l); continue
    kind,name,pay=m.groups()
    if name in done: continue
    cmd=('exec python3 '+pay) if kind=='PY' else 'exec $G --headless --path game --script '+pay
    mem={'test_walk_smooth':7,'test_region_valley_build':11,'test_draw_call_count':6,'test_overhaul_p4_valley_world':5.2,'test_overhaul_p6b_live_combat':5,'test_vault_fight':4.2}.get(name,0.3 if kind=='PY' else 3.3)
    lab=re.sub(r'[^\w.-]+','_',name); n+=1
    json.dump(dict(req=req,name=lab,wt=wt,cmd=cmd,guard=1800,mem=mem),open(f'/home/user/w/q/{prio}_{req}__{n:03d}_{lab}.json','w'))
print(n,'queued,',len(done),'done')
