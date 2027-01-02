#!/usr/bin/env python3
"""helping.py N: N more suites from the far end of GT3's sweep list that nobody has named; queued and written on my sweep page (pub it after)."""
import re,glob,json,subprocess,sys
W='/home/user/w/';R='0101_idle_sk-after-sweep_gt4';G=W+'hub/docs/cloud/gate/';N=int(sys.argv[1])
t=open(G+'RES_0101_idle_sk-after-sweep_gt3.md').read()
L=re.findall(r'\btest_\w+',re.search(r"Still GT3's, running or waiting: ([^*]+)\*\*",t)[1]);named=set(re.findall(r'(?m)^\| (test_\w+) \|',t))      # what GT3 has run since it wrote its list
for f in glob.glob(G+'RES_*sk-after*'):
    if not f.endswith('sweep_gt3.md'): named|=set(re.findall(r'\btest_\w+',open(f).read()))
J=[json.loads(l) for l in open(W+'jobs.jsonl')];named|={x['suite'] for x in J if x['req']==R}
files=subprocess.run(['git','-C',W+'070e4a28','ls-files','game'],capture_output=True,text=True).stdout
free=[s for s in L if s not in named and f'/{s}.gd' in files];take=free[-N:]
print(len(L),'in the list,',len(free),'free, taken:',*take)
q=[x for x in J if x['req']==R and x['label']=='test_place_worth'][0];p0=max(x["prio"] for x in J if x["req"]==R and x["prio"]<900)+1
open(W+'jobs.jsonl','a').write(''.join(json.dumps(dict(q,suite=s,label=s,prio=p0+i/1000,mem=5.0))+'\n' for i,s in enumerate(take)))
p=W+f'req/{R}.note';n=open(p).read();i=n.index('**Reds, one by one:**');u=subprocess.run(['date','-u','+%H:%M'],capture_output=True,text=True).stdout.strip()
open(p,'w').write(n[:i]+f"**Another helping, {u} UTC, for GT3, from the far end of its list, {len(take)} suites: {', '.join(take)}.**\n\n"+n[i:])
