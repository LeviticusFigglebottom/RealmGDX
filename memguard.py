#!/usr/bin/env python3
"""HOLD file = nobody may start. Reckons each running godot at max(rss, its known peak); room is asked for the next job in the queue."""
import glob,json,os,re,time,subprocess
W='/home/user/w'; LIM=12.8
CP={}
def peaks():
    pk={}
    for f in glob.glob(W+'/hub/docs/cloud/gate/RES_*_gt3.md'):
        try: t=open(f,errors='replace').read()
        except OSError: continue
        if '| seconds | peak GB |' in t:
            for m in re.finditer(r'^\| ([\w-]+)[^|]*\| [^|]*\| (\d+) \| ([\d.]+) \|',t,re.M): pk[m[1]]=max(pk.get(m[1],0),float(m[3]))
    for f in glob.glob(W+'/res/*/*.json'):
        try: d=json.load(open(f))
        except Exception: continue
        n=d['name'].split('.')[0]
        if isinstance(d['peak'],(int,float)): pk[n]=max(pk.get(n,0),d['peak'])
    pk.update(test_first_evening_keys=6.6,country_sums=3.6,test_region_lands=2.0,test_vault_crypt_walk=6.5,test_stairs_walked=8.0,test_region_far=6.5,test_home_land=6.5,test_db_boss_duels=max(3.9,pk.get('test_db_boss_duels',0)))
    try: CP.clear(); CP.update(json.load(open(W+'/core_peaks.json')))
    except Exception: pass
    return pk
pk=peaks(); t0=time.time()
while True:
    if time.time()-t0>60: pk=peaks(); t0=time.time()
    tot=0; n=0; what=[]
    for p in glob.glob('/proc/[0-9]*'):
        try:
            c=open(p+'/comm').read().strip()
            if c not in('godot','cc1plus','python3','ld'): continue
            r=int(open(p+'/statm').read().split()[1])*4096/2**30
            if c!='godot': tot+=r; continue
            a=open(p+'/cmdline').read().replace('\0',' ')
        except OSError: continue
        m=re.search(r'/([\w]+)\.gd',a); e=3.9 if "--import" in a else (CP[m[1]] if m[1] in CP else max(3.2,pk.get(m[1],4.6))) if m else 3.2
        tot+=max(r,e); n+=1; what.append((m[1] if m else 'import',round(max(r,e),1)))
    q=sorted(glob.glob(W+'/q/*.json')); nx=3.0; imp=any(x[0]=='import' for x in what); part=bool(glob.glob(W+'/tc_*.part'))
    if part and not imp: tot+=3.9; n+=1; what.append(('import to come',3.9))        # built, not yet importing: its room is taken already
    try:
        nx=min([json.load(open(f))['mem'] for f in q[:30]]+[4.0]) if q else 3.0      # the runner's own budget stops the big ones
        if imp or part: nx=max([json.load(open(f))['mem'] for f in q[:12]]+[3.3])   # the runner may pass over the first and take a big one
    except Exception: pass
    want=os.path.exists(W+'/PREPWAIT')                                              # an import asks for room: nobody else starts till it has it
    if want and tot+3.9<=LIM+0.6 and n<5: open(W+'/PREPOK','w').close()
    elif os.path.exists(W+'/PREPOK') and not want: os.unlink(W+'/PREPOK')
    hold=want or tot+nx>LIM or n>=5 or os.path.exists(W+'/PAUSE')
    if hold: open(W+'/HOLD','w').write(f'{tot:.1f} reckoned + {nx} next, {n} running {what}{" an import waits" if want else ""}\n')
    elif os.path.exists(W+'/HOLD'): os.unlink(W+'/HOLD')
    time.sleep(.7)
