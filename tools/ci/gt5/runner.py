#!/usr/bin/env python3
"""GT5 runner. Jobs are json files in gt/q, oldest name first. One verdict is pushed to the RES file as each job ends."""
import os,sys,json,time,re,glob,subprocess,threading,signal,shutil,datetime
B='/home/user/gt'; HUB='/home/user/hub'; W='/home/user/w'; CACHE='/home/user/.cache/realmgdx-cloud'
G=CACHE+'/godot/godot'; SLOTS=3; BUDGET=12.6; PREP=4.8
lock=threading.Lock(); running={}; prepping=set(); bad=set(); reslock=threading.Lock()
now=lambda f='%H:%M':datetime.datetime.utcnow().strftime(f)
def ev(s):
    with open(B+'/events.log','a') as f: f.write(now()+' '+s+'\n')
def push(msg,*files):
    r=subprocess.run([B+'/push.sh',msg,*files],capture_output=True,text=True)
    if r.returncode: ev('PUSH FAILED '+msg+' '+r.stderr[-300:])
def wt(c): return f'{W}/{c[:8]}'
def prep(c):
    d=wt(c); log=f'{B}/logs/prep_{c[:8]}.log'
    with open(log,'w') as f:
        ok=os.path.isdir(d) or subprocess.run(['git','-C','/home/user/RealmGDX','worktree','add','--detach',d,c],stdout=f,stderr=f).returncode==0
        env=dict(os.environ,REALMGDX_CLOUD_CACHE=CACHE)
        import fcntl
        with open(B+'/prep.lock','a') as lk:   # the same lock as prep.sh: never two builds of one worktree
            fcntl.flock(lk,fcntl.LOCK_EX)
            rc=0 if os.path.exists(d+'.ready') else subprocess.run(['bash','tools/ci/cloud_linux_toolchain.sh'],cwd=d,env=env,stdout=f,stderr=f).returncode if ok else 99
    with lock:
        prepping.discard(c)
        if rc==0: open(d+'.ready','w').close()
        else: bad.add(c); ev(f'PREP FAILED {c[:8]} rc={rc} see {log}')
def tree(pid):
    out=subprocess.run(['ps','-eo','pid=,pgid=,rss='],capture_output=True,text=True).stdout
    return sum(int(l.split()[2]) for l in out.splitlines() if l.split()[1]==str(pid))/1048576
BADL=re.compile(r'^\s+x |(^|\W)(FAIL|FAILED|not ok)\b|SCRIPT ERROR|Parse Error',re.M)
def run(j,path):
    d=wt(j['commit']); xdg=subprocess.check_output(['mktemp','-d',B+'/data/XXXXXX'],text=True).strip()
    log=f"{B}/logs/{j['req']}__{j['name'][:80]}.log"; j['log']=log
    env=dict(os.environ,XDG_DATA_HOME=xdg,REALMGDX_CLOUD_CACHE=CACHE,G=G,GODOT=G)
    t=time.time(); peak=0.0; to=False
    with open(log,'w') as f:
        p=subprocess.Popen(['bash','-c',j['cmd']],cwd=d,env=env,stdout=f,stderr=subprocess.STDOUT,start_new_session=True)
        while p.poll() is None:
            m=tree(p.pid); peak=max(peak,m)
            with lock: j['rss']=m
            if time.time()-t>j.get('timeout',1500): to=True; os.killpg(p.pid,signal.SIGKILL); p.wait(); break
            time.sleep(1)
    rc=p.returncode; txt=open(log,errors='replace').read()
    j.update(rc=rc,secs=int(time.time()-t),peak=round(peak,1),timeout_hit=to,se=len(re.findall(r'(?m)^\s*SCRIPT ERROR',txt)),
        orph=len(re.findall(r'(?im)^.*(orphan|leaked|still in use at exit).*$',txt)),others=j.get('others',0))
    shutil.rmtree(xdg,ignore_errors=True)
    # killed for memory: no verdict; it runs again, twice at most, with more room asked
    if rc in (-9,137) and not to and j.get('tries',0)<2:
        j['tries']=j.get('tries',0)+1; j['mem']=max(j.get('mem',3.5),peak)+0.6; [j.pop(k,None) for k in ('rc','rss','peak','secs')]
        json.dump(j,open(path,'w')); ev(f"KILLED for memory, runs again: {j['req']} {j['name']} peak={peak:.1f}")
        with lock: running.pop(path,None)
        return
    try:
        if j.get('post','row')=='row': report(j,txt)
        elif j['post']=='bots': bots(j,txt)
    except Exception as e: ev(f'REPORT ERROR {j["req"]} {j["name"]}: {e!r}')
    json.dump(j,open(f"{B}/done/{os.path.basename(path)}",'w'),indent=1)
    if os.path.exists(path): os.remove(path)
    ev(f"{'GREEN' if rc==0 and not j['se'] else 'RED'} {j['req']} {j['name']} rc={rc} timeout={to} {j['secs']}s peak={j['peak']} se={j['se']}")
    with lock: running.pop(path,None)
def report(j,txt):
    rel='docs/cloud/gate/RES_%s.md'%j['req']
    with reslock:
        p=f'{HUB}/{rel}'; s=open(p).read()
        v='PASS' if j['rc']==0 and not j['se'] else (f"**red** (exit 0, but {j['se']} SCRIPT ERRORs)" if j['rc']==0 else '**no end** (cut at %d s)'%j['timeout'] if j['timeout_hit'] else f"**red** (exit {j['rc']})")
        if j.get('tool') and j['rc']==0: v='exit 0'
        row=f"| {j['name']} | {v} | {j['secs']} | {j['peak']} | {j['se']} | {j['orph']} |"
        L=s.split('\n'); sep=max(i for i,l in enumerate(L) if l.startswith('|---')); k=sep
        while k+1<len(L) and L[k+1].startswith('|'): k+=1
        L.insert(k+1,row); s='\n'.join(L)
        m=re.search(r'^Still to come: (.*)$',s,re.M); left=[]
        if m:
            left=[x for x in m[1].split(', ') if x!=j['name']]
            s=s.replace(m[0],'Still to come: '+', '.join(left) if left else '')
        h=re.search(r'^# Result \S+ \(.*?(\d+) of (\d+)\)',s,re.M)
        s=s.replace(h[0],f"# Result {j['req']} ({'partial' if left else 'FINAL'}, {now()} UTC, by GT5; {int(h[1])+1} of {h[2]})",1)
        add=''
        if j.get('lines'):
            ls=[l for l in txt.splitlines() if re.search(j['lines'],l)]
            add=f"\n### {j['name']}: {len(ls)} lines\n```\n"+'\n'.join(ls)+"\n```\n"
        if j['rc']!=0 or j['se']:
            ls=[l[:900] for l in txt.splitlines() if BADL.search(l)][:40] or [l[:400] for l in txt.splitlines()[-15:]]
            add+=f"\n### {j['name']}: failing lines\n```\n"+'\n'.join(ls)+"\n```\n"
        s=s.replace(HUB,'').replace(wt(j['commit'])+'/','').rstrip('\n')+'\n'
        if add: s=s.replace('\n## Notes',add+'\n## Notes',1) if '\n## Notes' in s else s+add
        open(p,'w').write(s); push(f"GT5: {j['name'][:60]} of {j['req']}",rel)
def bots(j,txt):
    with reslock:
        g='docs/cloud/gate/RES_%s'%j['req']; p=f'{HUB}/{g}.md'; s=open(p).read()
        rows=[l for l in txt.splitlines() if l.startswith('BOT_ROW')]
        if rows: open(f'{HUB}/{g}_rows.md','a').write('\n'.join(rows)+'\n')
        L=s.split('\n'); k=max(i for i,l in enumerate(L) if l.startswith('|---'))
        while k+1<len(L) and L[k+1].startswith('|'): k+=1
        ex='124 (cut at 100 minutes)' if j['timeout_hit'] else ('137 (killed, probably for memory)' if j['rc'] in (-9,137) else j['rc'])
        L.insert(k+1,f"| {j['name']} | {ex} | {j['secs']} | {j['what']}; {len(rows)} rows |")
        b=[f"{j['name']}: {l}" for l in txt.splitlines() if re.match('BOT_SUMMARY|BOT_FAULT',l) or 'SCRIPT ERROR' in l]
        e=max(i for i,l in enumerate(L) if l=='```'); L[e:e]=b; s='\n'.join(L)
        n=len(open(f'{HUB}/{g}_rows.md').read().split('BOT_ROW'))-1 if os.path.exists(f'{HUB}/{g}_rows.md') else 0
        s=re.sub(r'BOT_ROW lines \d+',f'BOT_ROW lines {n}',s,1)
        left=[json.load(open(x))['name'] for x in glob.glob(B+'/q/*.json') if j['req'] in open(x).read()]; left=[x for x in left if x!=j['name']]
        ended=len(re.findall(r'(?m)^\| (?!part )\w',s))
        s=re.sub(r'^(# Result \S+) \(.*?\)',lambda m:f"{m[1]} ({'part' if left else 'FINAL'}, {now()} UTC, by GT5; {ended} parts ended"+(f", {len(left)} to come" if left else '')+")",s,1)
        if j['se']: s=re.sub(r'SCRIPT ERROR (\d+)',lambda m:f"SCRIPT ERROR {int(m[1])+j['se']}",s,1)
        open(p,'w').write(s); fs=[g+'.md']+([g+'_rows.md'] if rows else []); push(f"GT5: {j['name']} of {j['req']}",*fs)
def heart():
    last=0
    while True:
        if time.time()-last>840:
            last=time.time()
            with lock: r=' '.join(sorted(j['name'][:50] for j in running.values()))
            n=len(glob.glob(B+'/q/*.json')); f='docs/cloud/STATUS_GT5.md'
            with reslock:
                s=open(f'{HUB}/{f}').read()
                s=re.sub(r'^Heartbeat:.*$',lambda m:f"Heartbeat: {now('%Y-%m-%d %H:%M')} UTC; running: {r or 'nothing'}; {n} jobs queued or running",s,1,re.M)
                open(f'{HUB}/{f}','w').write(s); push('GT5: heartbeat',f)
        time.sleep(20)
def main():
    threading.Thread(target=heart,daemon=True).start()
    while True:
        busy=False
        for path in sorted(glob.glob(B+'/q/*.json')):
            if path in running: continue
            try: j=json.load(open(path))
            except Exception: continue
            c=j['commit']
            if c in bad: continue
            if not os.path.exists(wt(c)+'.ready'):
                with lock:
                    if not prepping and not any(x.get('alone') for x in running.values()) and len(running)<SLOTS and sum(max(x.get('mem',3.5),x.get('rss',0)) for x in running.values())+PREP<=BUDGET:
                        prepping.add(c); threading.Thread(target=prep,args=(c,),daemon=True).start()
                continue
            with lock:
                n=len(running)+len(prepping); need=j.get('mem',3.5)
                used=sum(max(x.get('mem',3.5),x.get('rss',0)) for x in running.values())+PREP*len(prepping)
                alone_now=any(x.get('alone') for x in running.values())
                if alone_now: break
                if j.get('alone'):
                    if n: 
                        if j.get('drain'): break
                        continue
                elif n>=SLOTS: continue
                elif used+need>BUDGET:
                    if need>=6: break  # a big one: start nothing behind it, or it waits for ever
                    continue
                j['others']=n; running[path]=j
            threading.Thread(target=run,args=(j,path),daemon=True).start(); time.sleep(3)
        time.sleep(4)
main()
