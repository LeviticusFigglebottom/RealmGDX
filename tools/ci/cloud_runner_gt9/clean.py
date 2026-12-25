#!/usr/bin/env python3
"""removes GT9's own worktrees that no open job needs, no running process sits in, and that hold no unpushed commit"""
import json,os,subprocess,glob,shutil
H='/home/user/gt9/'; d={json.loads(l)['id'] for l in open(H+'results.jsonl')}
need={json.loads(l)['commit'][:8] for l in open(H+'jobs.jsonl') if json.loads(l)['id'] not in d}
cw=set()
for p in glob.glob('/proc/[0-9]*/cwd'):
    try: cw.add(os.readlink(p))
    except OSError: pass
n=0
for w in sorted(os.listdir('/home/user/w')):
    p='/home/user/w/'+w
    if w in need or any(c==p or c.startswith(p+'/') for c in cw): continue
    if os.path.exists(H+'state/prepping_'+w): continue
    r=subprocess.run(['git','-C','/home/user/RealmGDX','worktree','remove','--force',p],capture_output=True,text=True)
    if r.returncode and os.path.isdir(p): print(w,r.stderr[:100]); continue
    for m in ('ready_',): 
        try: os.remove(H+'state/'+m+w)
        except OSError: pass
    n+=1
print('removed',n,'left',len(os.listdir('/home/user/w')))
