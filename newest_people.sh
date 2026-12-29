#!/bin/bash
# newest_people.sh <sha>: every waiting people job into the tree wpe, on <sha>; records and notes follow
cd /home/user/w; ./hop.sh wpe $1 | cut -c1-160; [ "$(git -C wpe rev-parse HEAD)" = "$(git -C wpe rev-parse $1)" ] || exit 1
python3 - "$1" <<'P'
import json,glob,os,re,sys
W='/home/user/w/'; s=sys.argv[1][:9]; d=json.load(open(W+'reqs.json')); rs={}
for f in glob.glob(W+'q/*_people_gt3__*.json'):
    j=json.load(open(f)); 
    if j['wt'].endswith('/wpr'): continue
    j['wt']=W+'wpe'; json.dump(j,open(f+'.t','w')); os.replace(f+'.t',f); rs.setdefault(j['req'],[]).append(j['name'])
for r,n in rs.items():
    done=glob.glob(W+f'res/{r}/*.json'); old=d[r]['commit']; p=W+f'res/{r}/NOTE.md'; os.makedirs(W+'res/'+r,exist_ok=True); t=open(p).read() if os.path.exists(p) else ''
    t=re.sub(r'(?m)^Still to come.*\n?','',t); 
    if done and old!=s: t+=f"\nStill to come on {s}, the newest commit of the branch: {', '.join(sorted(set(x.split('.')[0] for x in n)))}. Finished before it: on the commit in the head line or in this note.\n"
    elif not done: t=re.sub(r'(?m)^Run on \w+, the newe\w+ commit of the branch\.',f'Run on {s}, the newest commit of the branch.',t); d[r]['commit']=s
    open(p,'w').write(t)
json.dump(d,open(W+'reqs.json','w'),indent=1); print({r:len(n) for r,n in rs.items()})
P
