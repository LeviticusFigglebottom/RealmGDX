#!/usr/bin/env python3
"""GT4 job runner: jobs.jsonl in, results.jsonl out; renders and pushes each RES file as rows end."""
import json,os,re,signal,subprocess,time,glob,datetime
W='/home/user/w'; HUB=W+'/hub/docs/cloud'; GODOT='/home/user/.cache/realmgdx-cloud/godot/godot'
MAXJ=3; MAXM=12.3     # the cgroup allows 13.35 GB, all told
BIG={'test_hamlet_board':6,'test_tree_felling':5.8,'test_overhaul_p6b_live_combat':5.6,'test_every_script_loads':2.6,'test_site_dungeon_play':5.2,'test_z_first_hour':5,'test_town_three_days':5}
SMALL='test_soles test_saddle_fight test_overhaul_p6a_weapons test_bow_draw_pose test_projectile_aim test_windup_pose_face test_weapon_fit test_arm_clear test_hand_grip test_shoulder_attach test_cover test_anim_events test_at_ease test_data_packs test_panel_models'.split()
def rd(p):
    for k in range(25):
        try: return [json.loads(l) for l in open(p) if l.strip()]
        except FileNotFoundError: return []
        except ValueError: time.sleep(.2)      # half written: look again
    raise SystemExit('unreadable '+p)
def key(j): return j['req']+'|'+j['label']
over={}
def busy():
    return subprocess.run(['pgrep','-f','headless --path .*--import$'],stdout=subprocess.DEVNULL).returncode==0
def mem(j): return over.get(key(j)) or j.get('mem') or BIG.get(j['suite']) or (0.6 if j['suite'] in SMALL else 4.1)
def find(tree,s):
    return subprocess.run(['git','-C',f'{W}/{tree}','ls-files',f'game/**/{s}.gd',f'game/{s}.gd'],capture_output=True,text=True).stdout.split()
def cmdof(j):
    t=f"{W}/{j['tree']}"
    if j['suite'] in('data_tools','overhaul'):
        return ['bash',t+'/tools/ci/'+('data_tools_ci.sh' if j['suite']=='data_tools' else 'overhaul_checks_ci.sh')],'-'
    f=find(j['tree'],j['suite'])
    if len(f)!=1: return None,f'{len(f)} files of that name'
    p=f[0]; head=''.join(open(f'{t}/{p}',errors='replace').readlines()[:70])
    # only a fixed-fps named in the test's own comment head counts
    m=re.search(r'^\s*##?.*--fixed-fps[ =](\d+)',head,re.M)
    fps=j.get('fps') or (m and m.group(1))
    c=[GODOT,'--headless']+(['--fixed-fps',str(fps)] if fps else [])+['--path',t+'/game','--script','res://'+p[5:]]
    a=j.get('args') or []
    if a: c+=['--']+a
    return c,' '.join((['--fixed-fps '+str(fps)] if fps else [])+a) or '-'
def rss(pgid):
    tot=0
    for d in glob.glob('/proc/[0-9]*'):
        try:
            s=open(d+'/stat').read().rsplit(')',1)[1].split()
            if int(s[2])==pgid: tot+=int(s[21])*4096
        except Exception: pass
    return tot/2**30
def finish(j,rc,secs,peak,log):
    txt=open(log,errors='replace').read()
    se=len(re.findall(r'^SCRIPT ERROR',txt,re.M)); lk=re.search(r'(\d+) (?:ObjectDB instances|resources?) .*leaked',txt) or re.search(r'ObjectDB instances leaked.*?(\d+)?',txt)
    leak=(lk.group(1) if lk and lk.group(1) else ('yes' if lk else '-'))
    v='PASS' if rc==0 else ('killed for memory, no verdict' if rc in(-9,137) else ('TIME LIMIT' if rc=='timeout' else f'RED (exit {rc})'))
    if rc==0 and se: v=f'exit 0, but {se} SCRIPT ERROR'
    lines=[l[:600] for l in txt.splitlines() if re.search(r'^\s*(\[FAIL\]|FAIL\b|CHECK FAIL|SCRIPT ERROR|FAILED:)|^\s*\S*SUMMARY\b.*|\d+/\d+ (?:PASS|passed)',l)]
    if v=='PASS': lines=[]
    if v!='PASS' and not lines: lines=[l[:300] for l in txt.splitlines()[-12:]]
    keep=[l[:6000] for l in txt.splitlines() if j.get('keep') and re.search(j['keep'],l)]
    r=dict(j,verdict=v,rc=rc,secs=round(secs),peak=round(peak,1),se=se,leak=leak,lines=lines[:40],keeplines=keep[:400],at=time.time(),log=log)
    open(W+'/results.jsonl','a').write(json.dumps(r)+'\n'); print(time.strftime('%H:%M'),key(j),v,round(secs),flush=True)
def render(req):
    jobs=[j for j in rd(W+'/jobs.jsonl') if j['req']==req]; res=[r for r in rd(W+'/results.jsonl') if r['req']==req]
    drop={key(x) for x in rd(W+'/drop.jsonl')}
    done={r['label'] for r in res}; todo=[j['label'] for j in jobs if j['label'] not in done and key(j) not in drop]
    m=json.load(open(f'{W}/req/{req}.json')); now=datetime.datetime.now(datetime.timezone.utc).strftime('%H:%M')
    note=''
    if os.path.exists(f'{W}/req/{req}.note'): note=open(f'{W}/req/{req}.note').read().strip()+'\n\n'
    final=not todo and not m.get('hold')
    ok=sum(r['verdict']=='PASS' for r in res)
    o=f"# Result {m.get('name',req)} ({'final' if final else f'part, {now} UTC, {len(todo)} to come'})\n- branch: {m['branch']}; run on {', '.join(sorted({r['tree'] for r in res}) or [m['tree']])}; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 31 Dec)\n- {ok} pass, {len(res)-ok} not green; SCRIPT ERROR {sum(r['se'] for r in res)}\n\n{note}"
    if res:
        o+='| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |\n|---|---|---|---|---|---|---|---|\n'
        for r in res: o+=f"| {r['label']} | {r.get('with','-')} | {r['verdict']} | {r['secs']} | {r['peak']} | {r['se']} | {r['leak']} | {r['tree']} |\n"
        for r in res:
            if r['lines']: o+=f"\n{r['label']}, the failing lines:\n```\n"+'\n'.join(r['lines'])+'\n```\n'
            if r['keeplines']: o+=f"\n{r['label']}, the lines asked for:\n```\n"+'\n'.join(r['keeplines'])+'\n```\n'
    if todo: o+='\nTo come: '+', '.join(todo)+'\n'
    if m.get('old'): o+='\n## Rows of the session before (23 and 24 Dec)\n'+m['old']+'\n'
    o=o.replace(W+'/','').replace('/home/user/','')
    f=f"{HUB}/gate/RES_{m.get('name',req)}.md"; open(f,'w').write(o); return f,final
def push(msg,files):
    print(subprocess.run([W+'/bin/hub',msg]+files,capture_output=True,text=True).stdout.strip(),flush=True)
FOREIGN=set()
run={}; hb=time.time(); rendered={}
while True:
    done={key(r) for r in rd(W+'/results.jsonl')}|{key(x) for x in rd(W+'/drop.jsonl')}
    jobs=[j for j in rd(W+'/jobs.jsonl') if key(j) not in done]
    ch=set(); fg=[j for j in jobs if key(j) in FOREIGN]
    for k,(p,j,t0,log,pk) in list(run.items()):
        pk=max(pk,rss(p.pid)); run[k]=(p,j,t0,log,pk); rc=p.poll(); lim=j.get('limit',3000)
        if rc is None and time.time()-t0>lim:
            os.killpg(p.pid,signal.SIGKILL); p.wait(); rc='timeout'
        if rc==-9 and key(j) not in over:
            over[key(j)]=min(mem(j)+2.5,9); del run[k]; print(time.strftime('%H:%M'),'memory kill, again',k,flush=True); continue
        if rc==-15: del run[k]; print(time.strftime('%H:%M'),'stopped by hand, no verdict',k,flush=True); open(W+'/drop.jsonl','a').write(json.dumps(dict(req=j['req'],label=j['label']))+'\n'); jobs=[x for x in jobs if key(x)!=k]; continue
        if rc is not None: finish(j,rc,time.time()-t0,pk,log); del run[k]; ch.add(j['req'])
    waiting=sorted([j for j in jobs if key(j) not in run and key(j) not in FOREIGN and os.path.exists(f"{W}/{j['tree']}/.go")],key=lambda j:j.get('prio',5))
    for j in waiting:
        if key(j) in {key(r) for r in rd(W+'/results.jsonl')}: continue
        act=[x[1] for x in run.values()]+fg
        if any(a.get('alone') for a in act): break
        if j.get('alone') and act: break
        if len(act)>=MAXJ: break
        if sum(max(mem(a),0) for a in fg)+sum(max(mem(x[1]),x[4]+0.2) for x in run.values())+mem(j)>MAXM-(4.5 if busy() else 0):
            if j.get('prio',5)<0.01 and mem(j)<50: break      # what the lead wants first is not overtaken by smaller ones
            continue
        c,w=cmdof(j); j['with']=w; log=f"{W}/logs/{j['req']}__{j['label']}.log"
        if c is None:
            open(log,'w').write(w); finish(j,'none: '+w,0,0,log); ch.add(j['req']); continue
        x=f"{W}/xdg/{j['req']}__{j['label']}"; os.makedirs(x,exist_ok=True)
        env=dict(os.environ,XDG_DATA_HOME=x,XDG_CONFIG_HOME=x+'/c',XDG_CACHE_HOME=x+'/k',GODOT=GODOT,DATA_TOOLS_CI_OUT=x+'/out',**(j.get('env') or {}))
        p=subprocess.Popen(c,cwd=f"{W}/{j['tree']}",stdout=open(log,'w'),stderr=subprocess.STDOUT,stdin=subprocess.DEVNULL,env=env,start_new_session=True)
        run[key(j)]=(p,j,time.time(),log,0)
    if ch:
        fs=[render(r) for r in sorted(ch)]; push('GT4: '+', '.join(f'{r} {"final" if x[1] else "part"}' for r,x in zip(sorted(ch),fs)),[x[0] for x in fs])
    if time.time()-hb>1080:
        hb=time.time(); s=re.sub('[^A-Za-z0-9_ ,.()-]','',','.join(k.replace('|',' ') for k in run)) or 'nothing'
        subprocess.run(['flock',W+'/hub.lock','bash','-c',f"echo '- heartbeat {datetime.datetime.now(datetime.timezone.utc):%F %H:%M} UTC (running: {s}; {len(waiting)} waiting)' >> {HUB}/STATUS_GT4.md"])
        push('GT4: heartbeat',[HUB+'/STATUS_GT4.md'])
    open(W+'/state','w').write(time.strftime('%H:%M:%S ')+' ; '.join(f"{k} {round(time.time()-v[2])}s {v[4]:.1f}G" for k,v in run.items())+f' ; waiting {len(waiting)}\n')
    time.sleep(3)
