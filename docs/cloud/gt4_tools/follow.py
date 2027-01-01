#!/usr/bin/env python3
"""follow.py OLDREQ NEWREQ PRIO BASETREE [suites to add...]: my suites of OLDREQ that have not begun and that NEWREQ asks for again move there; BASETREE lends its import."""
import json,re,subprocess,sys
W='/home/user/w/';R='/home/user/RealmGDX';o,n,pr,base=sys.argv[1:5];oq=o+'_gt4'
subprocess.run(['git','-C',R,'fetch','-q','origin'])
t=subprocess.run(['git','-C',R,'show',f'origin/claude/cloud-hub:docs/cloud/gate/REQ_{n}.md'],capture_output=True,text=True,check=True).stdout
sha=re.search(r'commit: ([0-9a-f]+)',t)[1];ask=set(re.findall(r'\btest_\w+',t));st=open(W+'state').read()
D={(r['req'],r['label']) for f in('results.jsonl','drop.jsonl') for r in map(json.loads,open(W+f))}
mv=[j['label'] for j in map(json.loads,open(W+'jobs.jsonl')) if j['req']==oq and (oq,j['label']) not in D and f"{oq}|{j['label']} " not in st and j['label'] in ask]
S=mv+[s for s in sys.argv[5:] if s in ask and s not in mv]; print('moves:',mv,'adds:',S[len(mv):])
if not S: sys.exit()
out=subprocess.run(f'NOIMP=1 bin/take.py {n} {pr} --suites "{" ".join(S)}" | grep -E "^- taken|LEFT|NOTE|already|nothing"; bin/borrow.py {base} {sha[:8]}',shell=True,cwd=W,capture_output=True,text=True).stdout
print(out)
if 'taken by GT4' not in out: sys.exit('NOT MOVED: '+', '.join(S)+' stay where they are (named by others there?)')
if mv:
    open(W+'drop.jsonl','a').write(''.join(json.dumps(dict(req=oq,label=l))+'\n' for l in mv))
    open(W+f'req/{oq}.note','a').write(f"\n{', '.join(mv)}: superseded by {n}, see there ({sha[:8]}).\n")
    print(subprocess.run(['bin/pub',oq,f'GT4: {o}, what had not begun moves to {n}'],cwd=W,capture_output=True,text=True).stdout)
