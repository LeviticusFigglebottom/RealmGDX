#!/usr/bin/env python3
"""add.py prio req worktree suite[:args][@mem] ...   queue suites by name"""
import sys,json,subprocess,glob,os,re
prio,req,wt=sys.argv[1:4]
HEAVY={'test_town_every_house':(6.4,4500),'test_site_kept':(3.9,4000),'test_region_valley_build':(11,2400),'test_draw_call_count':(6,1500),'test_walk_smooth':(7,2400),'test_overhaul_p4_valley_world':(5.2,1500),'test_overhaul_p6b_live_combat':(5,1500),'test_vault_fight':(4.2,1500),'test_ride_roads':(3.5,2400),'data_tools':(3.2,6000),'test_n_fights_e2e':(3.4,2700),'test_out_of_the_water':(3.2,2700)}
for n,s in enumerate(sys.argv[4:]):
    m=re.match(r'([^:@#]+)(?::([^@#]*))?(?:@([\d.]+))?(?:#(.+))?$',s); name,args,mem,tag=m.groups()
    if name=='data_tools': cmd='bash tools/ci/data_tools_ci.sh'
    else:
        r=subprocess.run(f"cd {wt}/game && find . -name '{name}.gd' -not -path './.godot/*'|head -1",shell=True,capture_output=True,text=True).stdout.strip()
        if not r: print('NOT FOUND',name); continue
        ff='--fixed-fps 60 ' if 'fixed-fps 60' in open(f'{wt}/game/{r[2:]}').read() else ''   # weapons' suites as their head says
        cmd=f"exec $G --headless {ff}--path game --script res://{r[2:]}"+(f" -- {args}" if args else '')
    h=HEAVY.get(name,(4.9,2700)); label=name+(('_'+re.sub(r'\W+','_',args)) if args else '')+(('.'+tag) if tag else '')
    json.dump(dict(req=req,name=label,wt=wt,cmd=cmd,guard=h[1],mem=float(mem) if mem else h[0]),open(f"/home/user/w/q/{prio}_{req}__{n:03d}_{label}.json",'w'))
