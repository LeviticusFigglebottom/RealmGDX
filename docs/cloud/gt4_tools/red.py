#!/usr/bin/env python3
"""red.py old|new|open "text" [DROPROW...]: add a line on a red of the core list to its page; the rows' repeats are dropped."""
import json,sys,re
W='/home/user/w/';Q='1229_222413_lead-core_gt4';p=W+f'req/{Q}.note';s=open(p).read()
k,t=sys.argv[1:3]; t=f"- **{ {'old':'OLD','new':'NEW','open':'OPEN'}[k] }** {t}"
s=s.replace('**Reds so far:** none.','**Reds so far:**')
m=re.search(r'\*\*Reds so far:\*\*\n(?:- .*\n)*',s)
L=[x for x in m[0].splitlines()[1:]]+[t]; o={'NEW':0,'OPEN':1,'OLD':2}
L.sort(key=lambda x:o[re.match(r'- \*\*(\w+)',x)[1]])
s=s[:m.start()]+'**Reds so far:**\n'+'\n'.join(L)+'\n'+s[m.end():]; open(p,'w').write(s)
done={(r['req'],r['label']) for r in map(json.loads,open(W+'results.jsonl'))}
with open(W+'drop.jsonl','a') as f:
    for n in sys.argv[3:]:
        for j in map(json.loads,open(W+'jobs.jsonl')):
            if j['req']==Q and re.match(rf"row {n}: .*( on 86ae5988|, once more)$",j['label']) and (Q,j['label']) not in done: f.write(json.dumps(dict(req=Q,label=j['label']))+'\n')
