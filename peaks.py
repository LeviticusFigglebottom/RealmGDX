#!/usr/bin/env python3
"""set queued jobs' mem from the measured peaks (max over all RES of today plus 0.4)"""
import glob,json,re
pk={}
for f in glob.glob('/home/user/w/hub/docs/cloud/gate/RES_*_gt3.md'):
    t=open(f,errors='replace').read()
    if '| seconds | peak GB |' not in t: continue
    for m in re.finditer(r'^\| ([\w.-]+)[^|]*\| [^|]*\| (\d+) \| ([\d.]+) \|',t,re.M): pk[m[1]]=max(pk.get(m[1],0),float(m[3]))
for f in glob.glob('/home/user/w/res/*/*.json'):
    d=json.load(open(f)); n=d['name'].split('.')[0]; pk[n]=max(pk.get(n,0),d['peak'] if d['peak']!='-' else 0)
try: CP=json.load(open('/home/user/w/core_peaks.json'))
except Exception: CP={}
import os
PAD=0.6 if os.path.exists('/home/user/w/PAD') else 0.0      # an old runner with too big a budget still runs
c=0
for f in glob.glob('/home/user/w/q/*.json'):
    try: d=json.load(open(f))
    except Exception: continue
    if d['wt'].endswith(('tpl','tp2','tp3','tp4','tp5','tp6','tp7','tp8','tp9','qst','tqn','rms')):                  # journeys that begin as a player's does, with the new hall, need more
        n=d['name'].split('.')[0]; m=max(pk.get(n,0),CP.get(n,0)); d['mem']=1.0 if n=='data_tools' else round(m+.4,1) if 2.5<m<4.2 else round(max(5.5,m+.2),1); json.dump(d,open(f+'.t','w')); import os; os.replace(f+'.t',f); continue
    n=d['name'].split('.')[0]
    if n=='data_tools': d['mem']=1.0; json.dump(d,open(f,'w')); continue
    if n in pk and pk[n]<12 and not d.get('alone'):
        d['mem']=CP[n] if n in CP else max(3.5,round(pk[n]+.1,1)); d['mem']=round(d['mem']+PAD,1); c+=1
        import os
        if os.path.exists(f): json.dump(d,open(f+'.t','w')); os.replace(f+'.t',f)
print(len(pk),'peaks,',c,'jobs set')
