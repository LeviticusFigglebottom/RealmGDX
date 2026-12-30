#!/usr/bin/env python3
"""audit.py [--fix] : finished runs whose row is not in their RES file (a write can fall into another push's rebase); --fix writes them in"""
import json,glob,re,sys,subprocess
lost={}
for f in sorted(glob.glob('/home/user/gt/done/*.json')):
    j=json.load(open(f)); p=f"/home/user/hub/docs/cloud/gate/RES_{j['req']}.md"
    if not re.search(r'^\| '+re.escape(j['name'])+r' \|',open(p).read(),re.M): lost.setdefault(j['req'],[]).append(j); print('NO ROW',j['req'],j['name'],'rc',j['rc'],j['secs'])
if '--fix' in sys.argv:
    for r,js in lost.items():
        p=f"/home/user/hub/docs/cloud/gate/RES_{r}.md"; s=open(p).read(); L=s.split('\n'); k=max(i for i,l in enumerate(L) if l.startswith('|---'))
        while k+1<len(L) and L[k+1].startswith('|'): k+=1
        for j in js:
            v='PASS' if j['rc']==0 and not j['se'] else f"**red** (exit {j['rc']})"; L.insert(k+1,f"| {j['name']} | {v} | {j['secs']} | {j['peak']} | {j['se']} | {j['orph']} |"); k+=1
        s='\n'.join(L); m=re.search(r'^Still to come: (.*)$',s,re.M)
        if m:
            left=[x for x in m[1].split(', ') if x not in [j['name'] for j in js]]; s=s.replace(m[0],'Still to come: '+', '.join(left) if left else '')
        open(p,'w').write(s); subprocess.run(['/home/user/gt/push.sh','GT5: rows that were lost in '+r,f'docs/cloud/gate/RES_{r}.md'],stderr=subprocess.DEVNULL); print('written',r,len(js))
