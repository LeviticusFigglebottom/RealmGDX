#!/bin/bash
# sum.sh OUT REQ... : what woke me, each request in one line, its reds with their lines, what is new
cd /home/user/gt10; head -8 "$1" | cut -c1-700; shift; date -u
python3 - "$@" <<'P'
import json,sys,re
R={json.loads(l)['id']:json.loads(l) for l in open('results.jsonl')}; J=[json.loads(l) for l in open('jobs.jsonl')]
for q in sys.argv[1:]:
    j=[x for x in J if x['req']==q+'_gt10']; d=[x for x in j if x['id'] in R]
    print('##',q,len(j),'done',len(d),'green',sum(R[x['id']]['rc']==0 for x in d))
    for x in d:
        r=R[x['id']]
        if r['rc']:
            print('  ',x['suite'],x.get('tag',''),x['commit'][:8],'rc',r['rc'],r['secs'],'s')
            if r.get('log'):
                n=0
                for l in open(r['log'],errors='replace'):
                    if re.search(r'^ *(CHECK )?FAIL|\[FAIL\]|SCRIPT ERROR:',l) and n<3: print('       ',l.strip()[:230]); n+=1
P
./st.sh | tail -5; git -C /home/user/RealmGDX fetch -q origin; python3 round2.py 0 all 2>/dev/null | grep -v '^1231' | head -4 | cut -c1-250
git -C /home/user/RealmGDX show origin/claude/cloud-hub:docs/cloud/INBOX_GT10.md | grep '^### ' | tail -1; git -C /home/user/RealmGDX ls-tree --name-only origin/claude/cloud-hub docs/cloud/gate/ | grep -E 'REQ_010[1-9]_' | sort | tail -2; git -C /home/user/RealmGDX log -400 --format='%ci %s' origin/claude/cloud-hub | grep -vE 'GT[0-9]+' | head -4
