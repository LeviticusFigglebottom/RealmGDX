#!/usr/bin/env python3
"""add.py REQ name [name ...] : queue suites of a request (branch and commit from its REQ file).
 options: --commit=SHA --prio=N --alone=a,b --mem=name:GB --timeout=N --suffix=TXT (label suffix, e.g. _on_base) --new (write a fresh RES)"""
import sys,re,json,os,subprocess,time
B='/home/user/gt';HUB='/home/user/hub/docs/cloud/gate'
a=[x for x in sys.argv[1:] if not x.startswith('--')]; o=dict((x[2:].split('=',1)+[''])[:2] for x in sys.argv[1:] if x.startswith('--'))
req,names=a[0],a[1:]; q=open(f"{HUB}/REQ_{o.get('from',req)}.md").read()
br=re.search(r'branch: (\S+)',q)[1]; c=o.get('commit') or re.search(r'commit: (\w+)',q)[1]
R='/home/user/RealmGDX'; c=subprocess.check_output(['git','-C',R,'rev-parse',c],text=True).strip()
files=subprocess.check_output(['git','-C',R,'ls-tree','-r','--name-only',c,'game'],text=True).split()
mem=dict((k,float(v)) for k,v in (x.split(':') for x in o.get('mem','').split(',') if x)); mem={'test_region_close':5.5,'test_region_valley_build':11,'test_overhaul_p4_valley_world':5.5,'test_draw_call_count':6,'test_nature':5,**mem}
labels=[]; VAL=False
for i,n in enumerate(names):
    base,_,args=n.partition(' -- '); lab=(n if not args else base+'_'+re.sub(r'\W+','_',args))+o.get('suffix','')
    if base=='data_tools': cmd='bash tools/ci/data_tools_ci.sh'; to=2400
    elif base=='caches': cmd='bash tools/ci/shipped_cache_check.sh'; to=2400
    elif base=='op_lint': cmd='python3 tools/op_lint/op_lint.py; r=$?; echo op_lint exit code $r; exit $r'; to=900
    else:
        p=[f for f in files if f.endswith('/'+base+'.gd')]
        if not p: print('NOT FOUND',base); continue
        src=subprocess.check_output(['git','-C',R,'show',c+':'+p[0]],text=True); VAL=bool(re.search('living_valley|life_journey|story_play_lib|town_drive|LivingValley|qa_play',src)); src=src[:6000]; fx=re.search(r'--fixed-fps \d+(?=[^\n]*'+re.escape(base)+r'\.gd)',src); fx=' '+fx[0] if fx else ''
        cmd=f'exec $G --headless{fx} --path game --script res://{p[0][5:]}'+(f' -- {args}' if args else ''); to=int(o.get('timeout',1500))
    labels.append(lab)
    j=dict(req=req,branch=br,commit=c,name=lab,cmd=cmd,timeout=to,mem=mem.get(base,5.4 if VAL or re.search('enlist|crown|siege|_war_|magic_seat|story_|_live|followups|greets|teachers|errand|first_half|matters|one_truth|own_past|hurt_on|bout|as_told|test_life_|test_w_|country|take_over|lord|killing|errands|inn|flagon|town_|play|journey|e2e|valley|walked|evening|day|mouse|text_fit|pointer|page|pad_|keys|goal|hamlet|talk|villages|p6b',base) else 3.9),alone=base in o.get('alone','').split(','),drain=1)
    if 'lines' in o: j['lines']=o['lines']
    if 'env' in o: j['cmd']='export '+o['env']+'; '+j['cmd']
    if base=='op_lint': j['lines']='op_lint'; j['mem']=1
    json.dump(j,open(f"{B}/{'hold' if 'new' in o else 'q'}/{'3' if j['alone'] else o.get('prio','5')}_{int(time.time())}_{i:03d}_{req}__{lab[:80]}.json",'w'))
if 'new' in o:
    open(f'{HUB}/RES_{req}.md','w').write(f"""# Result {req} (partial, {time.strftime('%H:%M',time.gmtime())} UTC, by GT5; 0 of {len(labels)})
- taken by GT5, {time.strftime('%F %H:%M',time.gmtime())} UTC
- branch: {br} @ {c[:8]}; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, up to 2 other jobs beside

| suite | verdict | seconds | peak GB | SCRIPT ERROR | orphan/leak lines |
|---|---|---|---|---|---|

Still to come: {', '.join(labels)}
"""); 
    rc=subprocess.call([B+'/push.sh','GT5: takes '+req,f'docs/cloud/gate/RES_{req}.md'])
    if rc==2:  # somebody else was first: take my claim back
        import glob
        for f in glob.glob(f'{B}/hold/*_{req}__*.json'): os.remove(f)
        subprocess.call('cd /home/user/hub && (flock 9; git checkout -q -f --detach origin/claude/cloud-hub) 9>/home/user/gt/hub.lock',shell=True); print('LOST the claim',req)
    sys.exit(rc)
if 'extra' in o and labels:
    p=f'{HUB}/RES_{req}.md'; s=open(p).read(); h=re.search(r'^# Result \S+ \((?:final|FINAL|partial).*?(\d+) of (\d+)\)',s,re.M)
    s=s.replace(h[0],h[0].replace("FINAL","partial").replace("final","partial").replace(f'of {h[2]})',f'of {int(h[2])+len(labels)})'),1); t=', '.join(labels)
    if 'Still to come: ' in s: s=s.replace('Still to come: ','Still to come: '+t+', ',1)
    else:
        L=s.split('\n'); k=max(i for i,l in enumerate(L) if l.startswith('|---'))
        while k+1<len(L) and L[k+1].startswith('|'): k+=1
        L[k+1:k+1]=['','Still to come: '+t]; s='\n'.join(L)
    open(p,'w').write(s); sys.exit(subprocess.call([B+'/push.sh','GT5: cross-checks for '+req,f'docs/cloud/gate/RES_{req}.md']))
