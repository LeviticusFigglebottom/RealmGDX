#!/usr/bin/env python3
"""add.py REQ BRANCH COMMIT PRIO 'suite[ -- args][ ;; k=v ...]' ...   (one spec per arg); keeps an existing RES as base"""
import sys,json,time,os,shutil
H='/home/user/gt10';G='/home/user/hub/docs/cloud/gate/'
req,br,c,pr,*specs=sys.argv[1:]
import subprocess
if subprocess.run(['git','-C','/home/user/RealmGDX','cat-file','-e',c+'^{commit}'],capture_output=True).returncode: subprocess.run(['git','-C','/home/user/RealmGDX','fetch','-q','origin',br],check=True); subprocess.run(['git','-C','/home/user/RealmGDX','cat-file','-e',c+'^{commit}'],check=True)
have={json.loads(l)['id'] for l in open(H+'/jobs.jsonl')}; mine=any(i.startswith(req+'|') for i in have)
for x in ('','_rows'):
    f=G+'RES_%s%s.md'%(req,x)
    if not mine and os.path.exists(f): shutil.copy(f,H+'/state/base_'+req+x+'.md')
with open(H+'/jobs.jsonl','a') as f:
    for s in specs:
        s,_,o=s.partition(';;'); n,_,a=s.partition(' -- '); j=dict(req=req,branch=br,commit=c,prio=int(pr),suite=n.strip(),args=a.strip(),since=time.strftime('%Y-%m-%d %H:%M UTC',time.gmtime()))
        LONG={'test_wild_scenic_stand':3000,'test_wild_evenings_journey':3000,'test_wild_evenings_journey_2':3000,'test_wild_evenings_journey_3':3000,'test_home_land':2400,'test_wide_bodies':2400,'test_ride_roads':2400,'data_tools':2400,'test_house_room':2400,'test_out_of_the_water':2400,'test_place_bodies_stand':3000,'test_site_kept':5400,'test_country_kept':2400,'test_country_plants':2400}
        if j['suite'] in LONG: j['timeout']=LONG[j['suite']]
        for kv in o.split():
            k,v=kv.split('=',1); j[k]=int(v) if v.isdigit() else float(v) if k=='mem' else v
        j['chain']=os.environ['CHAIN'].split() if os.environ.get('CHAIN') else []
        j['id']='|'.join([req,c[:8],n.strip(),a.strip(),str(j.get('tag',''))])
        if j['id'] in have: print('dup',j['id']); continue
        f.write(json.dumps(j)+'\n'); print('added',j['id'])
