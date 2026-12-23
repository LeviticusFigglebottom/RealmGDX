#!/usr/bin/env python3
"""writes the section HANDOFF 23 Dec (text + the state of every request) into STATUS_GT3.md and pushes it"""
import json,glob,subprocess,time,os
W='/home/user/w'; H='## HANDOFF 23 Dec'
def load(p):
    for _ in range(40):
        try: return json.load(open(p))
        except ValueError: time.sleep(.25)
R=load(W+'/reqs.json'); run=load(W+'/running.json') or []; q={}
for f in glob.glob(W+'/q/*.json'):
    try: d=json.load(open(f))
    except Exception: continue
    q.setdefault(d['req'],[]).append(d['name'])
rows=[]
for r in sorted(set(q)|{x['req'] for x in run}):
    if r not in R: continue
    n=len([1 for f in glob.glob(f'{W}/res/{r}/*.json') if load(f)['verdict']=='PASS']); a=len(glob.glob(f'{W}/res/{r}/*.json'))
    o=[x['name'] for x in run if x['req']==r]; w=sorted(q.get(r,[]))
    rows.append(f"| {r} | {R[r]['branch']} {R[r]['commit'][:9]} | {n} green, {a-n} not | {', '.join(o) or '-'} | {', '.join(w) or '-'} |")
sec=f"{H}\n\n(state of {time.strftime('%H:%M',time.gmtime())} UTC, renewed by a script every quarter of an hour)\n\n"+open(W+'/handoff_text.md').read().rstrip()+"\n\n**Open requests**\n\n| request | branch, commit | done | running (lost if the box goes) | waiting |\n|---|---|---|---|---|\n"+'\n'.join(rows)+"\n\n"
subprocess.run(['git','-C',W+'/hub','fetch','-q','origin','claude/cloud-hub'])
t=subprocess.run(['git','-C',W+'/hub','show','origin/claude/cloud-hub:docs/cloud/STATUS_GT3.md'],capture_output=True,text=True).stdout
assert t.startswith('# STATUS GT3')
if H in t:
    i=t.index(H); j=t.index('\n## ',i+5)+1; t=t[:i]+sec+t[j:]
else:
    j=t.index('\n## ')+1; t=t[:j]+sec+t[j:]
p=W+'/stage/docs/cloud/STATUS_GT3.md'; os.makedirs(os.path.dirname(p),exist_ok=True); open(p,'w').write(t)
o=subprocess.run([W+'/say.sh','GT3: handoff','','docs/cloud/STATUS_GT3.md'],capture_output=True,text=True); print(time.strftime('%H:%M:%S',time.gmtime()),o.stdout.strip()[-60:],flush=True)
