#!/usr/bin/env python3
"""Queue runner. Jobs: q/<prio>_<req>__<name>.json {req,name,wt,cmd,guard,mem,alone}. Results: res/<req>/<name>.{log,json}"""
import glob,json,os,shutil,signal,subprocess,tempfile,time
W='/home/user/w'; MAXJ=4; BUDGET=12.8
run={}
def rss(pg):
    t=0
    for p in glob.glob('/proc/[0-9]*/stat'):
        try:
            f=open(p).read().rsplit(')',1)[1].split()
            if int(f[2])==pg: t+=int(f[21])*4096
        except Exception: pass
    return t/2**30
while True:
    for pid,j in list(run.items()):
        j['peak']=max(j['peak'],rss(pid)); rc=j['p'].poll(); j['el']=j.get('el',0)+(0 if os.path.exists(W+'/PAUSE') else min(5,time.time()-j.get('tl',j['t0']))); j['tl']=time.time(); el=j['el']; cut=False
        if rc is None and el>j['guard']:
            os.killpg(pid,signal.SIGKILL); rc=j['p'].wait(); cut=True
        if rc is None: continue
        try: os.killpg(pid,signal.SIGKILL)
        except ProcessLookupError: pass
        j['fh'].close(); txt=open(j['log'],errors='replace').read() if os.path.exists(j['log']) else ''
        v='PASS' if rc==0 else ('guard' if cut else ('killed (memory?)' if rc in(-9,137) else 'red'))
        d=dict(name=j['name'],verdict=v,rc=rc,sec=round(el),peak=round(j['peak'],1),se=('\n'+txt).count('\nSCRIPT ERROR'),leak='leaked at exit' in txt,beside=j['beside'],end=time.strftime('%H:%M',time.gmtime()))
        json.dump(d,open(j['log'][:-4]+'.json','w')); shutil.rmtree(j['xdg'],ignore_errors=True)
        del run[pid]; print(time.strftime('%H:%M:%S',time.gmtime()),j['req'],d,flush=True)
    for f in sorted(glob.glob(W+'/q/*.json')):
        if len(run)>=MAXJ or os.path.exists(W+'/HOLD'): break
        try: j=json.load(open(f))
        except Exception: continue
        tc=W+'/tc_'+os.path.basename(j['wt'])+'.log'
        if not(os.path.exists(tc) and 'native smoke OK' in open(tc,errors='replace').read()): continue
        used=sum(max(r['mem'],r['peak']) for r in run.values())
        if any(r.get('alone') for r in run.values()): break
        if j.get('alone') and run: break
        if run and used+j['mem']>BUDGET:
            if j.get('first'): break          # it has waited: nothing small slips in before it
            continue
        os.unlink(f); d=f"{W}/res/{j['req']}"; os.makedirs(d,exist_ok=True)
        j['log']=f"{d}/{j['name']}.log"; j['fh']=open(j['log'],'w'); j['xdg']=tempfile.mkdtemp(prefix='xdg.',dir=W)
        env=dict(os.environ,XDG_DATA_HOME=j['xdg'],REALMGDX_CLOUD_CACHE='/home/user/.cache/realmgdx-cloud',G='/home/user/.cache/realmgdx-cloud/godot/godot',OWN=j['xdg'],**j.get('env',{}))
        j['beside']=len(run); j['p']=subprocess.Popen(['bash','-c',j['cmd']],cwd=j['wt'],stdout=j['fh'],stderr=subprocess.STDOUT,env=env,start_new_session=True)
        j['t0']=time.time(); j['peak']=0; run[j['p'].pid]=j
        time.sleep(1)
    json.dump([dict(req=j['req'],name=j['name'],sec=round(time.time()-j['t0'])) for j in run.values()],open(W+'/running.json','w'))
    time.sleep(1)
