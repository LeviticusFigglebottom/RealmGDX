#!/usr/bin/env python3
"""giveback.py REQ[:suite,suite] ... : rows not begun go back to everybody, named in the RES file"""
import json,sys,datetime,subprocess
H='/home/user/gt6/';log=open(H+'logs/runner.log').read();dn={json.loads(l)['id'] for l in open(H+'results.jsonl')};t=datetime.datetime.now(datetime.timezone.utc).strftime('%H:%M')
want={a.split(':')[0]:(a.split(':')[1].split(',') if ':' in a else None) for a in sys.argv[1:]};L=[];free={}
allj=[json.loads(l) for l in open(H+'jobs.jsonl')]
for j in allj:
    if j['req'] in want and j['id'] not in dn and 'start '+j['id']+'\n' not in log and (want[j['req']] is None or j['suite'] in want[j['req']]): free.setdefault(j['req'],[]).append(j); continue
    L.append(j)
open(H+'jobs.jsonl','w').writelines(json.dumps(j)+'\n' for j in L)
for r,js in free.items():
    open(H+'notes/%s.md'%r,'a').write('\n**Free for all again, %s UTC (not begun here):** %s\n'%(t,'; '.join(j['suite']+(' -- '+j['args'] if j['args'] else '')+(' `REALM_REGION=1 Y_BODIES=%s`'%j['env']['Y_BODIES'] if j.get('env',{}).get('Y_BODIES') else '') for j in js)))
    if any(j['req']==r for j in L): subprocess.run(['python3',H+'runner.py',r])
    else:
        f='/home/user/hub/docs/cloud/gate/RES_%s.md'%r; open(f,'w').write('# Result %s (GT6)\n'%r+open(H+'notes/%s.md'%r).read()); subprocess.run([H+'push.sh','GT6 gives back '+r,'docs/cloud/gate/RES_%s.md'%r])
    print(r,[j['suite'] for j in js])
