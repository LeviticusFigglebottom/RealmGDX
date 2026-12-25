#!/usr/bin/env python3
"""HOLD file = nobody may start. Reckons each running godot at max(rss, its known peak); room is asked for the next job in the queue."""
import glob,json,os,re,time,subprocess
W='/home/user/w'; LIM=13.0
def peaks():
    pk={}
    for f in glob.glob(W+'/hub/docs/cloud/gate/RES_*.md'):
        try: t=open(f,errors='replace').read()
        except OSError: continue
        if 'peak GB' in t:
            for m in re.finditer(r'^\| ([\w-]+)[^|]*\| [^|]*\| (\d+) \| ([\d.]+) \|',t,re.M): pk[m[1]]=max(pk.get(m[1],0),float(m[3]))
    for f in glob.glob(W+'/res/*/*.json'):
        try: d=json.load(open(f))
        except Exception: continue
        n=d['name'].split('.')[0]
        if isinstance(d['peak'],(int,float)): pk[n]=max(pk.get(n,0),d['peak'])
    pk.update(test_region_lands=2.0,test_region_far=6.5,test_home_land=6.5,test_db_boss_duels=max(3.9,pk.get('test_db_boss_duels',0))); return pk
pk=peaks(); t0=time.time()
while True:
    if time.time()-t0>300: pk=peaks(); t0=time.time()
    tot=0; n=0; what=[]
    for p in glob.glob('/proc/[0-9]*'):
        try:
            c=open(p+'/comm').read().strip()
            if c not in('godot','cc1plus','python3','ld'): continue
            r=int(open(p+'/statm').read().split()[1])*4096/2**30
            if c!='godot': tot+=r; continue
            a=open(p+'/cmdline').read().replace('\0',' ')
        except OSError: continue
        m=re.search(r'/([\w]+)\.gd',a); e=2.9 if '--import' in a else pk.get(m[1],3.0) if m else 3.0
        tot+=max(r,e); n+=1; what.append((m[1] if m else 'import',round(max(r,e),1)))
    q=sorted(glob.glob(W+'/q/*.json')); nx=3.0; imp=any(x[0]=='import' for x in what); part=bool(glob.glob(W+'/tc_*.part'))
    if part and not imp: tot+=2.9; n+=1; what.append(('import to come',2.9))        # built, not yet importing: its room is taken already
    try:
        nx=json.load(open(q[0]))['mem'] if q else 3.0
        if imp or part: nx=max([json.load(open(f))['mem'] for f in q[:12]]+[3.3])   # the runner may pass over the first and take a big one
    except Exception: pass
    want=os.path.exists(W+'/PREPWAIT')                                              # an import asks for room: nobody else starts till it has it
    if want and tot+2.9<=LIM and n<5: open(W+'/PREPOK','w').close()
    elif os.path.exists(W+'/PREPOK') and not want: os.unlink(W+'/PREPOK')
    hold=want or tot+nx>LIM or n>=5 or os.path.exists(W+'/PAUSE')
    if hold: open(W+'/HOLD','w').write(f'{tot:.1f} reckoned + {nx} next, {n} running {what}{" an import waits" if want else ""}\n')
    elif os.path.exists(W+'/HOLD'): os.unlink(W+'/HOLD')
    time.sleep(.7)
