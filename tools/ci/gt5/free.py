#!/usr/bin/env python3
"""free.py [maxrank] : suites of today's open requests that no RES file of any runner names, by the lead's order. Prints 'rank req branch sha: suites'."""
import subprocess,re,sys
H='origin/claude/cloud-hub'; g=lambda *a:subprocess.run(['git','-C','/home/user/hub',*a],capture_output=True,text=True).stdout
mx=int(sys.argv[1]) if len(sys.argv)>1 else 3
fs=g('ls-tree','--name-only',H,'docs/cloud/gate/').split(); q=g('show',H+':docs/cloud/gate/QUEUE.md')
struck=set(re.findall(r'(1[0-3]\d\d_\d{6}_[\w-]+)',q.split('## Struck')[1].split('**First')[0])) if '## Struck' in q else set()
def rank(n,b):
    l=n.split('_',2)[2]
    if l.startswith('switch-'): return 0
    if re.search('pc-playtest3|prod-weapons-(aim|near|cloak|watch)',b) or re.match('motion',l): return 1
    if re.match(r'(country|look|worldgen|nature|perf|slopes|weapons-slopes)',l) and 'worldgen-places' not in b: return 2
    if re.search('-bodies|worldgen-places',b) or l.startswith('creatures'): return 3
    if re.match(r'claude/cloud-(y|z|n|mq|dg|w|we|db)',b): return 4
    return 5
out=[]
for f in fs:
    m=re.search(r'/REQ_(1231_.*|01\d\d_\d{6}_.*)\.md$',f)
    if not m or m[1] in struck: continue
    n=m[1]; s=g('show',f'{H}:{f}'); b=(re.search(r'branch: (\S+)',s) or [0,'?'])[1]; r=rank(n,b)
    if r>mx: continue
    c=(re.search(r'commit: (\w+)',s) or [0,'?'])[1]; st=(re.search(r'suites: (.*)',s) or [0,''])[1].replace(',',' ').split()
    res=''.join(g('show',f'{H}:{x}') for x in fs if f'/RES_{n}' in x)
    if re.search(r'superseded|struck',res[:1500],re.I) or re.search(r'(?i)withdrawn by',s): continue
    if re.search(r'(?i)taken by GT\d+[^\n]*(\ball\b(?! seven)|\bboth\b)',res): continue
    if re.search(r'^# Result \S+ \([^\n]*taken by GT\d+[^:\n]*\)\s*$',res,re.M|re.I): continue
    whole=bool(re.search(r'(?i)taken by',res)) and not re.search(r'(?i)taken by GT\d+[^\n]*(test_|:)',res)
    for lo,hi in re.findall(r'rows (\d+) to (\d+)',res): st=[x for i,x in enumerate(st,1) if not int(lo)<=i<=int(hi)]
    fr=[x for x in st if re.match(r'(test_)?\w+$',x) and not re.search(r'\b'+re.escape(x)+r'\b',res)]
    if fr: out.append((r,n,f"{r} {n} {b} {c[:8]}{' (RES exists)' if res else ''}: {' '.join(fr)}"))
for o in sorted(out): print(o[2][:900])
