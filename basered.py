#!/usr/bin/env python3
"""basered.py <req prefix>: each row of these requests that is not green runs once more with REALM_REGION=0 (T's rule: whose is the red)"""
import glob,json,os,sys,time
W='/home/user/w'; pre=sys.argv[1]; done=set()
while True:
    for f in glob.glob(f'{W}/res/{pre}*/*.json'):
        if f in done: continue
        try: d=json.load(open(f))
        except Exception: continue
        done.add(f); r=os.path.basename(os.path.dirname(f)); n=d['name']
        if d['verdict']=='PASS' or n in ('test_z_belorgard_fit','test_story_play_crown','test_story_anchor_reach') or '.region_0' in n or '.run2' in n: continue
        nm=n+'.region_0'
        if os.path.exists(f'{W}/res/{r}/{nm}.json'): continue
        wt=W+('/switch' if n in ('test_site_kept','test_we_horse_keys','test_save_memory') else '/pcon'); import subprocess
        p=subprocess.run(f"cd {wt}/game && find . -name '{n.split('.')[0]}.gd' -not -path './.godot/*'|head -1",shell=True,capture_output=True,text=True).stdout.strip()
        if not p: continue
        json.dump(dict(req=r,name=nm,wt=wt,cmd=f"exec $G --headless --path game --script res://{p[2:]}",guard=2700,mem=3.6,env=dict(REALM_REGION='0')),open(f'{W}/q/00_{r}__{nm}.json','w')); print(time.strftime('%H:%M:%S'),nm,flush=True)
    time.sleep(4)
