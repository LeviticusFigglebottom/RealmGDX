#!/bin/bash
# parts.sh: requests of rank 1 and 2 from today whose suites nobody names (from the RES files, by words)
cd /home/user/hub/docs/cloud/gate; python3 - "$@" <<'P'
import glob,re,sys,time
pat=re.compile(sys.argv[1] if len(sys.argv)>1 else r'weapons|motion|playtest|country|look|worldgen|nature|perf|slopes|bod|people|creatures|join|switch|cloud')
for f in sorted(glob.glob('REQ_1224_1[7-9]*')+glob.glob('REQ_1224_2*')+glob.glob('REQ_1225*')):
    n=f[4:-3]
    if not pat.search(n): continue
    s=set(re.findall(r'\btest_\w+',open(f).read())); t={}
    for r in glob.glob(f'RES_{n}*.md'):
        x=open(r).read(); head=re.split(r'(?i)free for all|still to come|not (mine|taken)',x)
        for q in s:
            if re.search(r'\b'+q+r'\b',x): t.setdefault(q,[]).append(r[4+len(n):-3] or 'main')
    print(n,len(s),'suites; unnamed:',' '.join(sorted(s-set(t)))[:700] or '-','| files:',' '.join(r[4+len(n):-3] or 'main' for r in sorted(glob.glob(f'RES_{n}*.md'))))
P
