#!/usr/bin/env python3
"""Queue: jobs/<prio>_<name>.json {tree,name,script,args,env,alone,timeout}. Starts one when memory allows, at most MAX."""
import json,os,subprocess,time,glob,re,shutil,sys
Q=os.path.dirname(os.path.abspath(__file__)); W=os.path.dirname(Q)
import os.path; G=os.path.expanduser('~/.cache/realmgdx-cloud/godot/godot'); run={}
def avail():
    return int(re.search(r'MemAvailable:\s+(\d+)',open('/proc/meminfo').read())[1])/1e6
def rss(pid):
    try: return int(re.search(r'VmHWM:\s+(\d+)',open(f'/proc/{pid}/status').read())[1])/1e6
    except Exception: return 0
last=0
while True:
    for n in list(run):
        r=run[n]; r['peak']=max(r['peak'],rss(r['p'].pid)); rc=r['p'].poll()
        if rc is None and time.time()-r['t']>r['j'].get('timeout',3600): r['p'].kill(); r['p'].wait(); rc=124
        if rc is None: continue
        r['f'].close(); txt=open(r['log'],errors='replace').read()
        se=len(re.findall(r'^SCRIPT ERROR:',txt,re.M))
        v='PASS' if rc==0 and not se else 'FAIL'
        with open(Q+'/results.txt','a') as f: f.write(f"{time.strftime('%H:%M')} {v} {n} rc={rc} se={se} {int(time.time()-r['t'])}s {r['peak']:.1f}GB {r['sha']}\n")
        shutil.rmtree(r['xdg'],ignore_errors=True); del run[n]
    jobs=sorted(glob.glob(Q+'/jobs/*.json')); MAX=int(open(Q+'/max').read()) if os.path.exists(Q+'/max') else 3
    if jobs and len(run)<MAX and not any(r['j'].get('alone') for r in run.values()) and time.time()-last>25 and (avail()>5.2 or not run):
        jf=jobs[0]; j=json.load(open(jf))
        if not(j.get('alone') and run):
            n=j['tree']+'.'+j['name']+j.get('tag',''); os.rename(jf,jf+'.done')
            t=W+'/'+j['tree']; xdg=f'{Q}/xdg_{n}'; os.makedirs(xdg,exist_ok=True); log=f'{Q}/logs/{n}.log'; f=open(log,'w')
            env=dict(os.environ,XDG_DATA_HOME=xdg,GODOT_EXE=G,**j.get('env',{}))
            cmd=j['cmd'] if 'cmd' in j else [G,'--headless','--path','game']+j.get('pre',[])+['--script',j['script']]+(['--']+j['args'] if j.get('args') else [])
            sha=subprocess.run(['git','rev-parse','--short','HEAD'],cwd=t,capture_output=True,text=True).stdout.strip()
            run[n]=dict(p=subprocess.Popen(cmd,cwd=t,stdout=f,stderr=subprocess.STDOUT,env=env,start_new_session=True),f=f,log=log,t=time.time(),j=j,peak=0,xdg=xdg,sha=sha); last=time.time()
    open(Q+'/running.txt','w').write('\n'.join(f"{n} {int(time.time()-r['t'])}s" for n,r in run.items())+f'\n{len(jobs)} queued, {avail():.1f} GB free\n')
    time.sleep(3)
