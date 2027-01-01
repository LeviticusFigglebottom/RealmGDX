#!/usr/bin/env python3
"""GT6 job runner: jobs.jsonl in, results.jsonl + RES files out. One worktree a commit, up to 4 jobs, memory budget."""
import json,os,re,subprocess,threading,time,tempfile,shutil,signal
H='/home/user/gt6'; HUB='/home/user/hub'; REPO='/home/user/RealmGDX'
CACHE='/home/user/.cache/realmgdx-cloud'; G=CACHE+'/godot/godot'
MAXJ=4; MEM=13.0; DEF=5.6
lk=threading.Lock(); running={}; tries={}; skipped={}; foreign=set()   # foreign: begun by an earlier runner that only drains
def need(j):
    try: k=json.load(open(H+'/state/mem.json')).get(j['suite'])
    except Exception: k=None
    if j.get('commit') and not os.path.exists(H+'/state/ready_'+j['commit'][:8]): j=dict(j,mem=max(j.get('mem',0),4.3)); k=DEF if k is None else k     # the import of its tree alone takes 4 GB
    return min(max(j.get('mem',0), max(k+0.3,1.0) if k is not None else (1.0 if j.get('mem') else DEF)),12)
def oomkilled():
    return set(re.findall(r'Killed process (\d+)',subprocess.run(['dmesg'],capture_output=True,text=True).stdout))
def learn(suite,gb):
    f=H+'/state/mem.json'
    with lk:
        try: d=json.load(open(f))
        except Exception: d={}
        d[suite]=max(d.get(suite,0),round(gb,1)); json.dump(d,open(f,'w'))
CG='/sys/fs/cgroup/memory'+next((l.split(':')[2].strip() for l in open('/proc/self/cgroup') if ':memory:' in l),'')
def availgb():       # what is free under the container's own limit (14.3 GB here), not the machine's
    try: return min((int(open(CG+'/memory.limit_in_bytes').read())-int(re.search(r'^total_rss (\d+)',open(CG+'/memory.stat').read(),re.M)[1]))/1e9, int(re.search(r'MemAvailable:\s+(\d+)',open('/proc/meminfo').read())[1])/1e6)
    except Exception: return int(re.search(r'MemAvailable:\s+(\d+)',open('/proc/meminfo').read())[1])/1e6
def utc(): return time.strftime('%Y-%m-%d %H:%M UTC',time.gmtime())
def rd(f):
    for k in range(40):                                   # somebody may be writing it this very moment
        try: return [json.loads(l) for l in open(f) if l.strip()]
        except FileNotFoundError: return []
        except ValueError: time.sleep(0.25)
    return [json.loads(l) for l in open(f) if l.strip()]

def log(*a): print(utc(),*a,flush=True)
def push(msg,*files):
    r=subprocess.run([H+'/push.sh',msg,*files],capture_output=True,text=True); log(msg,'|',(r.stdout+r.stderr).strip()[-200:]); return r.returncode==0
def prep(c):
    """make the worktree; returns (ok, message)"""
    d='/home/user/w/'+c[:8]; mark=H+'/state/prepping_'+c[:8]
    if os.path.exists(H+'/state/ready_'+c[:8]): return True,d
    import fcntl
    with open(H+'/state/lock_'+c[:8],'w') as lf:          # the runner and prefetch.py may want the same tree
        fcntl.flock(lf,fcntl.LOCK_EX)
        if os.path.exists(H+'/state/ready_'+c[:8]): return True,d
        open(mark,'w').close()
        try: return prep2(c,d)
        finally: os.path.exists(mark) and os.remove(mark)
def prep2(c,d):
    if not os.path.isdir(d):
        r=subprocess.run(['git','-C',REPO,'worktree','add','--detach',d,c],capture_output=True,text=True)
        if r.returncode: return False,'worktree: '+r.stderr[-600:]
    lf=H+'/logs/tc_'+c[:8]+'.log'
    with open(lf,'w') as f:
        r=subprocess.run(['bash','tools/ci/cloud_linux_toolchain.sh'],cwd=d,stdout=f,stderr=subprocess.STDOUT,env=dict(os.environ,REALMGDX_CLOUD_CACHE=CACHE))
    if r.returncode: return False,'toolchain rc=%d: '%r.returncode+open(lf,errors='replace').read()[-1200:]
    open(H+'/state/ready_'+c[:8],'w').close(); return True,d
def find(d,s):
    for root,ds,fs in os.walk(d+'/game'):
        ds[:]=[x for x in ds if x!='.godot']
        if s+'.gd' in fs: return os.path.relpath(os.path.join(root,s+'.gd'),d+'/game')
def fixed(path):
    """the test's own head asks for a fixed frame rate: --fixed-fps N, else ''"""
    try: L=open(path,errors='replace').read().splitlines()[:60]
    except Exception: return ''
    for l in L:
        m=re.search(r'godot\b.*--fixed-fps[ =](\d+)',l)
        if l.strip().startswith('#') and m and '--script' in l: return m[1]
    return ''
def run(j):
    c=j['commit']; res=dict(id=j['id'],t0=time.time())
    ok,d=prep(c)
    out=H+'/logs/%s.log'%re.sub(r'[^\w.=-]+','_',j['id'])[:180]
    if not ok: res.update(rc=-1,secs=0,err=d,log='')
    else:
        xdg=tempfile.mkdtemp(prefix='xdg_',dir=H+'/state'); env=dict(os.environ,XDG_DATA_HOME=xdg,REALMGDX_CLOUD_CACHE=CACHE,**j.get('env',{}))
        if j['suite']=='data_tools': cmd=['bash','tools/ci/data_tools_ci.sh']
        elif j.get('cmd'): cmd=['bash','-c',j['cmd']]
        else:
            p=find(d,j['suite'])
            ff=(fixed(d+'/game/'+p) if p and not j.get('nofix') else ''); res['fps']=ff
            cmd=[G,'--headless']+(['--fixed-fps',ff] if ff else [])+['--path','game','--script','res://'+p]+(['--']+j['args'].split() if j.get('args') else []) if p else None
        if cmd is None: res.update(rc=-2,secs=0,err='no such suite on this commit',log='')
        else:
            o0=oomkilled(); pids=set(); t=time.time(); to=j.get('timeout',2400 if j['suite'] in('test_out_of_the_water','test_country_kept') else 1500); peak=0
            with open(out,'w') as f:
                pr=subprocess.Popen(cmd,cwd=d,stdout=f,stderr=subprocess.STDOUT,env=env,start_new_session=True)
                cut=False
                while pr.poll() is None:
                    time.sleep(2)
                    try: q=[x.split() for x in subprocess.run(['ps','-o','pid=,rss=','--sid',str(pr.pid)],capture_output=True,text=True).stdout.splitlines()]; pids|={x[0] for x in q}; peak=max(peak,sum(int(x[1]) for x in q))
                    except Exception: pass
                    if time.time()-t>to: cut=True; os.killpg(pr.pid,signal.SIGKILL); pr.wait(); break
            if pr.returncode==0 or peak>2.5e6: learn(j['suite'],peak/1e6)
            if pr.returncode!=0 and not cut and (oomkilled()-o0)&pids and tries.get(j['id'],0)<2:
                tries[j['id']]=tries.get(j['id'],0)+1; learn(j['suite'],peak/1e6+1.5); shutil.rmtree(xdg,ignore_errors=True)
                with lk: running.pop(j['id'],None)
                log('OOM during',j['id'],'rc',pr.returncode,'- run again'); return
            res.update(rc=pr.returncode,secs=round(time.time()-t),cut=cut,peak=round(peak/1e6,1),log=out)
        shutil.rmtree(xdg,ignore_errors=True)
    with lk:
        running.pop(j['id'],None)
        with open(H+'/results.jsonl','a') as f: f.write(json.dumps(res)+'\n')
    log('done',j['id'],'rc',res['rc'],res['secs'],'s peak',res.get('peak'))
    if '_switch-' in j['req'] and 'switch-country' not in j['req'] and res['rc'] not in (0,-1,-2) and not j.get('tag'):      # red with the country on: once with it off
        k=dict(j,tag='country_off',env={'REALM_REGION':'0'},prio=j.get('prio',5)+3); k['id']='|'.join([k['req'],k['commit'][:8],k['suite'],k.get('args',''),k['tag']])
        with lk: open(H+'/jobs.jsonl','a').write(json.dumps(k)+'\n')
    try: render(j['req'])
    except Exception as e: log('render',repr(e))
def lines(p):
    try: return open(p,errors='replace').read().splitlines()
    except Exception: return []
ANSI=re.compile(r'\x1b\[[0-9;]*m')
def san(s): return ANSI.sub('',s).replace('/home/user/w/','<wt>/').replace('/home/user/','~/')
def render(req):
    js=[j for j in rd(H+'/jobs.jsonl') if j['req']==req]
    rs={r['id']:r for r in rd(H+'/results.jsonl')}
    done=[j for j in js if j['id'] in rs]; todo=len(js)-len(done)
    f=HUB+'/docs/cloud/gate/RES_%s.md'%req
    base=H+'/state/base_'+req+'.md'          # what another session had written: kept
    head=open(base).read().rstrip()+'\n\n---\n\n## Carried on by the new GT6 session, %s\n'%js[0].get('since','') if os.path.exists(base) else '# Result %s (%s, by GT6)\n'%(req,'part, %d to come'%todo if todo else 'FINAL, complete')
    red=[j for j in done if rs[j['id']]['rc'] not in (0,-2)]; miss=[j for j in done if rs[j['id']]['rc']==-2]
    se=0; rows=[]; blocks=[]; leaks=0; rowfile=[]
    for j in done:
        r=rs[j['id']]; L=lines(r['log']) if r['log'] else []
        n=sum('SCRIPT ERROR' in l and not re.search(r'\b(0|no) SCRIPT ERROR|\[PASS\]',l) for l in L); se+=n
        k=[l for l in L if re.search(r'ObjectDB instances (were )?leaked|orphan|resources still in use',l,re.I)]; leaks+=len(k)
        nm=j['suite']+(' -- '+j['args'] if j.get('args') else '')+(' (%s)'%j['tag'] if j.get('tag') else '')+(' [--fixed-fps %s]'%r['fps'] if r.get('fps') else '')
        v='pass' if r['rc']==0 else ('**CUT at %d s**'%r['secs'] if r.get('cut') else ('**NOT RUN**' if r['rc'] in(-1,-2) else '**FAIL** rc=%d'%r['rc']))
        rows.append('| %s | %s | %s | %d | %s | %d |'%(nm,j['commit'][:8],v,r['secs'],r.get('peak',''),n))
        if r['rc']!=0:
            if r.get('err'): b=[r['err']]
            else:
                b=[l for l in L if re.search(r'^\s*x |\[?FAIL|SCRIPT ERROR|Parse Error|^SUMMARY|checks,|signal 11|\bRED\b',l) and not re.search(r'\b0 fail',l,re.I)][:40]
                if not b or r.get('cut'): b+=['... last lines:']+L[-12:]
            blocks.append('**%s** @ %s (rc=%d, %d s)\n```\n%s\n```\n'%(nm,j['commit'][:8],r['rc'],r['secs'],'\n'.join(san(x)[:600] for x in b)))
        if j.get('show'):
            b=[l for l in L if re.search(j['show'],l)][:2500]
            blocks.append('%s @ %s, lines asked for:\n```\n%s\n```\n'%(nm,j['commit'][:8],'\n'.join(san(x)[:400000] for x in b) or '(none printed)'))
        if j.get('rows'):
            rowfile+=[san(l) for l in L if l.startswith(('BOT_ROW','BOT_SUMMARY'))]
    note=''
    if os.path.exists(H+'/notes/%s.md'%req): note=open(H+'/notes/%s.md'%req).read().rstrip()+'\n\n'
    b0=js[0]
    s=head+'- branch: %s @ %s; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly\n'%(b0['branch'],b0['commit'][:8])
    s+='- **%d pass, %d red, %d to come**; SCRIPT ERROR lines: %d; leak or orphan lines: %d\n\n%s'%(len(done)-len(red)-len(miss),len(red),todo,se,leaks,('%d name(s) not on the branch, not run.\n\n'%len(miss) if miss else '')+note)
    s+='| suite | commit | verdict | s | peak GB | SCRIPT ERROR |\n|---|---|---|---|---|---|\n'+'\n'.join(rows)+'\n\n'+'\n'.join(blocks)
    with lk: open(f,'w').write(s)
    fs=[f]
    if rowfile:
        rf=HUB+'/docs/cloud/gate/RES_%s_rows.md'%req; rb=H+'/state/base_'+req+'_rows.md'
        t=(open(rb).read().rstrip()+'\n' if os.path.exists(rb) else '')+'\n'.join(rowfile)+'\n'
        open(rf,'w').write(t); fs.append(rf)
    push('GT6: %s, %d to come'%(req,todo),*fs)
def heartbeat():
    f=HUB+'/docs/cloud/STATUS_GT6.md'
    js=rd(H+'/jobs.jsonl'); dn={r['id'] for r in rd(H+'/results.jsonl')}
    with lk: run_=[(j['req']+' '+j['suite'])[:90] for j in running.values()]
    w=len([j for j in js if j['id'] not in dn])-len(run_)
    t=open(f).read()
    t=re.sub(r'^Heartbeat: .*$',lambda m:'Heartbeat: %s (running: %s; %d suites waiting)'%(utc(),', '.join(run_) or 'nothing',w),t,count=1,flags=re.M)
    open(f,'w').write(t); push('GT6: heartbeat',f)
def main():
    hb=0
    if os.path.exists(H+'/state/foreign'):
        for j in rd(H+'/jobs.jsonl'):
            if j['id'] in open(H+'/state/foreign').read().splitlines(): running[j['id']]=j; foreign.add(j['id'])
    while True:
        if time.time()-hb>840: hb=time.time(); threading.Thread(target=heartbeat,daemon=True).start()
        if not os.path.exists(H+'/state/pause_%d'%os.getpid()):
            dn={r['id'] for r in rd(H+'/results.jsonl')}
            with lk:
                oom=open(H+'/logs/runner.log').read() if foreign else ''
                for i in [i for i in foreign if i in dn or oom.rfind('OOM during '+i+' ')>oom.rfind('start '+i+'\n')]: running.pop(i,None); foreign.discard(i)
            todo=[j for j in rd(H+'/jobs.jsonl') if j['id'] not in dn and j['id'] not in running]
            todo.sort(key=lambda j:j.get('prio',5))
            blocked=False; secs=dict(json.load(open(H+'/state/secs.json'))) if os.path.exists(H+'/state/secs.json') else {}
            for r in rd(H+'/results.jsonl'):
                if r.get('rc') in (0,1) and r.get('secs'): secs[r['id'].split('|')[2]]=r['secs']
            for j in todo:
                if blocked and secs.get(j['suite'],250)>330: continue
                with lk:
                    used=sum(need(x) for x in running.values())+3.0*len([f for f in os.listdir(H+'/state') if f.startswith('prepping_') and f[9:] not in {x['commit'][:8] for x in running.values()}]); n=len(running)
                    prepping={x['commit'] for x in running.values() if not os.path.exists(H+'/state/ready_'+x['commit'][:8])}
                    if n>=MAXJ: break
                    if n>0 and (used+need(j)>MEM or availgb()<need(j)+0.9):
                        if need(j)>=12 and j.get('prio',5)<=-15: break          # this one wants the box alone: nothing new beside it
                        if 'z-b9-core' not in j['req'] and time.time()-skipped.setdefault(j['id'],time.time())>(60 if j.get('prio',5)<=-5 else 1200): blocked=True   # a big one is not starved by long ones; short ones may pass
                        continue
                    if j['commit'] in prepping or os.path.exists(H+'/state/prepping_'+j['commit'][:8]): continue
                    running[j['id']]=j
                log('start',j['id']); threading.Thread(target=run,args=(j,),daemon=True).start(); time.sleep(1)
                if need(j)>=1.5: break
        elif not [i for i in running if i not in foreign]: log('drained, this runner ends'); time.sleep(25); return
        time.sleep(8)
import sys
if __name__=='__main__':
    if len(sys.argv)>1: [render(r) for r in sys.argv[1:]]
    else: main()
