#!/usr/bin/env python3
# sw.py LIST N [PRIO]: claims the next N suites of 1224_233500_switch-LIST that no RES file names, and queues them (red ones once more with REALM_REGION=0)
import sys,re,json,glob,os,subprocess,time
R='/home/user/gt7'; G='docs/cloud/gate/'; HB='/home/user/hub'
lst,n=sys.argv[1],int(sys.argv[2]); prio=sys.argv[3] if len(sys.argv)>3 else '03'
q=f'1224_233500_switch-{lst}'; me=q+'_gt7'
def git(*a): return subprocess.run(['git','-C',HB,*a],capture_output=True,text=True).stdout
subprocess.run(['flock',R+'/hub.lock','git','-C',HB,'fetch','-q','origin','claude/cloud-hub'])
F=[f for f in git('ls-tree','--name-only','origin/claude/cloud-hub',G).split() if f.startswith(f'{G}RES_{q}')]
req=git('show',f'origin/claude/cloud-hub:{G}REQ_{q}.md'); s=re.search(r'^- suites: (.*)$',req,re.M)[1].split()
txt=' '.join(git('show','origin/claude/cloud-hub:'+f) for f in F if '_gt7' not in f)
d=json.load(open(R+'/desc.json')); mine=d.get(me,{}).get('names',[])
free=[x for x in s if not re.search(r'\b'+x+r'\b',txt) and x not in mine]
take=free[:n]; print(lst,'free',len(free),'of',len(s),'| take',' '.join(take) or '-')
if not take: sys.exit()
rows={}
for l in open('/home/user/logs/core_sw2.txt'):
    p=l.split(None,2)
    if len(p)==3 and p[0].startswith('GODOT'): rows[p[1]]=p[2].strip()
extra={'test_every_foe_hurts','test_bare_foes_aim','test_yard_lessons_near'}
gone=[]; seeds=[]
for x in take:
    scr=rows.get(x)
    if not scr:
        f=glob.glob(f'/home/user/w/sw2/game/**/{x}.gd',recursive=True)
        if not f: gone.append(x); continue
        scr='res://'+f[0].split('/game/',1)[1]
    a=scr.split(); head=''.join(open('/home/user/w/sw2/game/'+a[0][6:]).readlines()[:45]); fps='--fixed-fps 60 ' if '--fixed-fps 60' in head or x in extra else ''
    j=dict(req=me,tree='sw2',suite=x,prio=prio,base='sw20',guard=1800,args=[],kind='sh',id=re.sub(r'\W','_',me+'_'+x),
      script=f'unset REALM_REGION; case "$XDG_DATA_HOME" in *_base) export REALM_REGION=0;; esac; exec "$GODOT" --headless {fps}--path game --script '+' '.join(a))
    json.dump(j,open(f'{R}/jobs/{prio}_{s.index(x):03d}_{j["id"]}.json','w'))
    seeds.append(json.dumps(dict(id='seed_'+x,req='seed',tree='-',suite=x,rc=0,secs=0,se=0,fails=[],nfails=0,summ=[],orph=[],peak=3900,beside=0,end='',tail=[],alone=False)))
open(R+'/results.jsonl','a').write('\n'.join(seeds)+'\n')
mine+=take; d=json.load(open(R+'/desc.json')); e={me:dict(what=f'claude/pc-country-on 4d04747b0 since 00:06 UTC, claude/cloud-t-switch d7bfed25c before (T, INBOX; every row says its commit), REALM_REGION unset (the open country ON). **Taken by GT7, {time.strftime("%H:%M",time.gmtime())} UTC the last of them: '+', '.join(mine)+'.** What is not named here is not mine.'+(f' On no path of this sha: {", ".join(gone)}.' if gone else ''),base='the same sha with REALM_REGION=0 (green there = it is the switch, red there = it is the tree)',names=mine,shas=1)}
e.update({k:v for k,v in d.items() if k!=me}); json.dump(e,open(R+'/desc.json','w'),indent=1)
subprocess.run(['python3',R+'/render.py']); subprocess.run(['flock',R+'/hub.lock',R+'/push.sh',f'GT7: takes a part of {q}'])
