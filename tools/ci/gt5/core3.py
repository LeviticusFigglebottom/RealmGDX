#!/usr/bin/env python3
"""core3.py FROM TO : queue my rows of the lead's full batch (part 3 of 6: rows 3, 9, 15 ...) between two row numbers; memory from the hub's old rows"""
import re,glob,subprocess,sys
a,b=int(sys.argv[1]),int(sys.argv[2]); G='/home/user/hub/docs/cloud/gate/'
rows=[l.split() for l in open('/home/user/gt/core.txt') if re.match(r'(PY|GODOT)',l)]
mine=[(i,rows[i-1]) for i in range(3,len(rows)+1,6) if a<=i<=b]
peak={}
for f in glob.glob(G+'RES_122[5-9]*'):
    s=open(f,errors='replace').read(); col=None
    for l in s.splitlines():
        c=[x.strip() for x in l.strip('|').split('|')] if l.startswith('|') else []
        if any('peak' in x.lower() for x in c): col=[i for i,x in enumerate(c) if 'peak' in x.lower()][0]
        elif c and col is not None and len(c)>col:
            m=re.match(r'(test_\w+)',c[0]); 
            try: v=float(c[col])
            except ValueError: continue
            if m and 0<v<14: k=re.sub(r'_(again|on_).*','',m[1]); peak[k]=max(peak.get(k,0),v)
print('rows',len(mine),'known memory',sum(r[1] in peak for _,r in mine)); T=[r[1] for _,r in mine if r[0].startswith('GODOT')]
print('python rows',[(i,r) for i,r in mine if r[0]=='PY'])
mem=','.join(f"{t}:{max(3.2,peak[t]+0.2) if t in peak else 4.8:.1f}" for t in T); req='1229_222413_lead-core_gt5'
import os
o='--extra' if os.path.exists(G+f'RES_{req}.md') else '--new'
print(' '.join(f"{i}:{r[1]}" for i,r in mine))
if '--dry' not in sys.argv: sys.exit(subprocess.call(['python3','/home/user/gt/add.py',req,*T,'--from=1229_222413_lead-core',o,'--prio=3','--timeout=2700','--mem='+mem]))
