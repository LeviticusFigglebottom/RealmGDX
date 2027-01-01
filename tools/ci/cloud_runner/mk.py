#!/usr/bin/env python3
# mk.py REQ TREE PRIO BASE suite[:args] ...   (rows looked up in CI list of the tree, else by file name)
import sys,json,re,subprocess,glob,os
R='/home/user/gt7'
req,tree,prio,base,*ss=sys.argv[1:]
rows={}
for l in open(f'/home/user/logs/core_{tree}.txt') if os.path.exists(f'/home/user/logs/core_{tree}.txt') else []:
    p=l.split(None,2)
    if len(p)==3 and p[0].startswith(('PY','GODOT')): rows[p[1]]=(p[0],p[2].strip())
fps={'test_yard_lessons_near','test_every_foe_hurts','test_bare_foes_aim'}
for n,s in enumerate(ss):
    name,_,a=s.partition(':'); j=dict(req=req,tree=tree,suite=s,prio=prio,base=None if base=='-' else base,guard=1800,args=a.split() if a else [],kind='godot')
    if name=='data_tools': j.update(kind='sh',script='bash tools/ci/data_tools_ci.sh',guard=2700)
    elif name in rows and rows[name][0]=='PY': j.update(kind='py',args=json.load(open(R+'/pyrows.json'))[name])
    else:
        if name in rows: j['script']=rows[name][1]
        else:
            f=[x for x in glob.glob(f'/home/user/w/{tree}/game/**/{name}.gd',recursive=True)]
            if not f: print('MISSING',name); continue
            j['script']='res://'+f[0].split('/game/',1)[1]
    head=''.join(open(f'/home/user/w/{tree}/game/'+j['script'][6:]).readlines()[:45]) if j['kind']=='godot' and os.path.exists(f'/home/user/w/{tree}/game/'+j['script'][6:]) else ''
    if name in fps or '--fixed-fps 60' in head: j['pre']=['--fixed-fps','60']
    if name in('test_region_valley_build',): j['alone']=True
    if name=='lords2': j['guard']=5400
    if name=='test_life_regard': j['guard']=3600
    if name in('test_ride_roads','test_ways_ridden','test_house_room'): j['guard']=2700
    j['id']=re.sub(r'[^A-Za-z0-9_]','_',f'{req}_{s}'); json.dump(j,open(f'{R}/jobs/{prio}_{n:03d}_{j["id"]}.json','w'))
    # a suite that starts a whole journey holds 4 to 5 GB since the open country is on: say so to the driver before its first run
    if j['kind']=='godot' and not (os.path.exists(R+'/results.jsonl') and any(json.loads(l)['suite']==s for l in open(R+'/results.jsonl'))):   # never seen here: reckon it as a journey
        open(R+'/results.jsonl','a').write(json.dumps(dict(id='seed_'+name,req='seed',tree='-',suite=s,rc=0,secs=0,se=0,fails=[],nfails=0,summ=[],orph=[],peak=4900,beside=0,end='',tail=[],alone=False))+'\n')
