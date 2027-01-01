#!/usr/bin/env python3
"""GT7 driver: runs jobs from jobs/*.json (sorted by prio, seq), at most N at a time with a memory gate; results.jsonl.
job: {id,req,tree,suite,script,args,pre,guard,prio,kind,alone,heavy,after}"""
import json,os,subprocess,time,glob,shutil,re,sys
R='/home/user/gt7'; G='/home/user/.cache/realmgdx-cloud/godot/godot'; W='/home/user/w'
for d in ('jobs','logs','ud'): os.makedirs(f'{R}/{d}',exist_ok=True)
def avail(): return int(re.search(r'MemAvailable:\s+(\d+)',open('/proc/meminfo').read())[1])//1024
def rss(pg):
    t=0
    for s in glob.glob('/proc/[0-9]*/stat'):
        try:
            x=open(s).read().rsplit(')',1)[1].split()
            if int(x[2])==pg: t+=int(x[21])*4//1024
        except Exception: pass
    return t
run={}; last=0
LIM=12600
known={}
def load_known():
    if os.path.exists(R+'/results.jsonl'):
        for l in open(R+'/results.jsonl'):
            try: o=json.loads(l)
            except Exception: continue      # a line a full disk has cut
            known[o['suite']]=max(known.get(o['suite'],0),o['peak'])
def need(s):
    if not known.get(s) and known.get(s.split(':')[0]): s=s.split(':')[0]      # a special run is as large as its plain suite
    return max(1200,int(known[s]*1.04)) if known.get(s) else 4900
def fits(j):
    if not run: return True      # an empty box takes anything, or a wrong reckoning stops the whole queue
    # shells may use about 13.4 GB together; reserve what each running suite is known or likely to reach
    # young ones: what they are known to reach; after five minutes: the most of the last three minutes and a tenth
    r=sum(max(int(x['peak']*1.03),need(x['j']['suite'])) if time.time()-x['t']<300 else int(max(m for _,m in x['h'])*1.12) for x in run.values())
    return r+min(need(j['suite']),9000)<=LIM and avail()-need(j['suite'])>1500
def maxjobs():
    try: return int(open(R+'/max').read()) or 1      # (0: only the old driver holds still)
    except Exception: return 4
def start(j,path):
    ud=f'{R}/ud/{j["id"]}'; shutil.rmtree(ud,ignore_errors=True); os.makedirs(ud)
    log=f'{R}/logs/{j["id"]}.log'; tree=f'{W}/{j["tree"]}'
    env=dict(os.environ,XDG_DATA_HOME=ud,GODOT_EXE=G,GODOT=G,REALMGDX_CLOUD_CACHE='/home/user/.cache/realmgdx-cloud')
    if j['kind']=='godot': c=[G,'--headless',*j.get('pre',[]),'--path','game','--script',j['script'],*(['--',*j['args']] if j.get('args') else [])]
    elif j['kind']=='py': c=['python3',*j['args']]
    else: c=['bash','-c',j['script']]
    p=subprocess.Popen(['timeout','--kill-after=15',str(j.get('guard',1800)),*c],cwd=tree,env=env,stdin=subprocess.DEVNULL,stdout=open(log,'w'),stderr=subprocess.STDOUT,start_new_session=True)
    run[p.pid]=dict(j=j,p=p,t=time.time(),peak=0,h=[(time.time(),0)],beside=len(run),log=log,ud=ud,path=path); os.rename(path,path+'.run')
def finish(r):
    j=r['j']; rc=r['p'].returncode; txt=open(r['log'],errors='replace').read(); L=txt.splitlines()
    se=sum(l.startswith('SCRIPT ERROR') for l in L)
    fl=[l.strip()[:420] for l in L if re.match(r'\s*(-- )?(\[?FAIL\b|FAILED|\[FAIL|CHECK FAIL)',l) or l.startswith('SCRIPT ERROR')]
    summ=[l.strip()[:200] for l in L if re.search(r'SUMMARY|\d+ failed|checks, |ALL PASS|\d+/\d+ PASS',l)][-1:]
    orph=[l.strip()[:160] for l in L if re.search(r'instances? (were )?leaked|orphan',l,re.I)][-2:]
    o=dict(id=j['id'],req=j['req'],tree=j['tree'],suite=j['suite'],rc=rc,secs=round(time.time()-r['t']),se=se,fails=fl[:14],nfails=len(fl),summ=summ,orph=orph,peak=r['peak'],beside=r['beside'],end=time.strftime('%H:%M',time.gmtime()),tail=[l[:240] for l in L if l.strip()][-6:],alone=j.get('alone',False))
    open(f'{R}/results.jsonl','a').write(json.dumps(o)+'\n')
    os.path.exists(r['path']+'.run') and os.rename(r['path']+'.run',r['path']+'.done'); shutil.rmtree(r['ud'],ignore_errors=True)
    bad=rc!=0 or se
    if bad and (rc in(-9,137) or 'exit 137' in txt[-3000:] or re.search(r'(?m)^Killed$|: Killed ',txt[-3000:])) and not j.get('retry'):
        k=dict(j,id=j['id']+'_alone',alone=False,retry=1); json.dump(k,open(f'{R}/jobs/{j["prio"]}_000b_{k["id"]}.json','w'))
    elif bad and j.get('core') and not j.get('second'):
        for t,x,n in ((j['tree'],'alone','950'),(j['cbase'],'base','960')):
            k=dict(j,id=j['id']+'_'+x,tree=t,second=1,core=0,alone=(x=='alone'),isbase=int(x=='base')); json.dump(k,open(f'{R}/jobs/{j["prio"]}_{n}_{k["id"]}.json','w'))
    elif bad and j.get('base') and j['tree']!=j['base']:
        k=dict(j,id=j['id']+'_base',tree=j['base'],base=None,isbase=1); json.dump(k,open(f'{R}/jobs/{j["prio"]}_000b_{k["id"]}.json','w'))
while True:
    for pid,r in list(run.items()):
        m=rss(pid); r['peak']=max(r['peak'],m); r['h']=[(t,x) for t,x in r['h'] if time.time()-t<180]+[(time.time(),m)]
        try:      # a game that writes an error each frame fills the disk in half an hour: 300 MB are enough to see why
            if r['p'].poll() is None and os.path.getsize(r['log'])>300e6:
                r['p'].terminate(); time.sleep(3)
                with open(r['log'],'rb') as f: h=f.read(2000000)
                open(r['log'],'wb').write(h+b'\nGT7: ended by the runner, the log had passed 300 MB\n')
        except Exception: pass
        if r['p'].poll() is None and time.time()-r['t']>300 and time.time()-r.get('c',0)>60:
            r['c']=time.time()
            try:
                if time.time()-os.path.getmtime(r['log'])>600 and '\nSCRIPT ERROR' in open(r['log'],errors='replace').read()[-3000:]: open(r['log'],'a').write('\nGT7: ended by the runner, silent for ten minutes after a SCRIPT ERROR\n'); r['p'].terminate()
            except Exception: pass
        if r['p'].poll() is not None: del run[pid]; finish(r)
    alone=any(r['j'].get('alone') for r in run.values())
    if len(run)<maxjobs() and not alone and time.time()-last>12 and avail()>3500:
        load_known(); skipped=None
        for f in sorted(glob.glob(f'{R}/jobs/*.json')):
            try: j=json.load(open(f))
            except Exception: continue
            if not os.path.exists(f'{R}/ready/{j["tree"]}'): continue
            if j.get('isbase') and j['kind']=='godot' and not os.path.exists(f'{W}/{j["tree"]}/game/'+j['script'][6:]):
                open(f'{R}/results.jsonl','a').write(json.dumps(dict(id=j['id'],req=j['req'],tree=j['tree'],suite=j['suite'],rc='absent',secs=0,se=0,fails=[],nfails=0,summ=[],orph=[],peak=0,beside=0,end='',tail=[],alone=False))+'\n'); os.rename(f,f+'.done'); continue
            if j.get('alone') and run: break
            if not j.get('alone') and not fits(j):
                if time.time()-os.path.getmtime(f)<2400: continue      # a smaller one may go first; who has waited 40 minutes holds the line
                break
            if skipped and j['prio']!=skipped: break
            start(j,f); last=time.time(); break
    time.sleep(2)
