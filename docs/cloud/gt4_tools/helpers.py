#!/usr/bin/env python3
"""helpers.py: rows of part 2 that another runner names in a lead-core page and that have not run here: drop them."""
import json,re,subprocess
W='/home/user/w/';Q='1229_222413_lead-core_gt4';H='origin/claude/cloud-hub'
g=lambda *a:subprocess.run(['git','-C',W+'hub',*a],capture_output=True,text=True).stdout
g('fetch','-q'); r=lambda f:[json.loads(l) for l in open(W+f) if l.strip()]
d={x['label'] for x in r('results.jsonl')+r('drop.jsonl') if x['req']==Q}; st=open(W+'state').read()
J=[j for j in r('jobs.jsonl') if j['req']==Q and re.match(r'row \d+: \w+$',j['label']) and j['label'] not in d and j['label'] not in st]
for f in g('ls-tree','--name-only',H,'docs/cloud/gate/').split():
    if 'RES_1229_222413_lead-core' in f and not f.endswith('_gt4.md'):
        t=g('show',f'{H}:{f}'); hit=[j for j in J if re.search(r'\b'+j['label'].split(': ')[1]+r'\b',t)]
        part2=re.findall(r'[^\n]*part 2[^\n]*',t)
        if part2: print(f[-9:],'says:',*[x[:300] for x in part2[:3]])
        if hit:
            print(f[-9:],'names',len(hit),':',', '.join(j['label'][4:] for j in hit)[:900])
            with open(W+'drop.jsonl','a') as o: o.writelines(json.dumps(dict(req=Q,label=j['label'],by=f[-7:-3]))+'\n' for j in hit)
print('open rows here',len(J))
