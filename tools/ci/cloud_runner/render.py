#!/usr/bin/env python3
import json,glob,time,collections,os,sys
R='/home/user/gt7'; H='/home/user/gt7/out/docs/cloud'
D=json.load(open(R+'/desc.json')); res=collections.defaultdict(list)
if os.path.exists(R+'/results.jsonl'):
    for l in open(R+'/results.jsonl'): o=json.loads(l); res[o['req']].append(o)
left=collections.Counter()
for f in glob.glob(R+'/jobs/*.json')+glob.glob(R+'/jobs/*.run'):
    try: left[json.load(open(f))['req']]+=1
    except Exception: pass
now=time.strftime('%Y-%m-%d %H:%M UTC',time.gmtime()); status=[]
import re
def wide(o):
    try: L=open(f"{R}/logs/{o['id']}.log",errors='replace').read().splitlines()
    except Exception: return o['fails']
    f=[l.strip()[:420] for l in L if (re.search(r'\bFAIL(ED)?\b|\bBAD\b|CHECK FAIL',l) and not re.search(r'\b0 (FAIL|failed)|FAIL(S|ED)?[:=]? 0\b',l,re.I)) or l.startswith('SCRIPT ERROR') or 'Parse Error' in l]
    return f[:40]
SHA={'b9y':'8858bd92','b9z':'9ea60e94','b9l':'6535d6f3','b9k':'63154ca6','b7':'b9474058','b9':'dca0b2f0','sw1':'d7bfed25','sw0':'d7bfed25','sw2':'4d04747b','sw20':'4d04747b','n5':'51f024dd','n5b':'c51d725a','pl3':'b39e1a4d','pl3b':'a3cfded7','pl3c':'85539dd1','pl3d':'5ab9c11b'}
def sh(o,d): return f" [{SHA[o['tree']]}]" if d.get('shas') and o['tree'] in SHA else ''
def bad(o): return o['rc']!=0 or o['se']
def vd(o): return 'does not exist there' if o['rc']=='absent' else ('green' if not bad(o) else f"RED too (rc {o['rc']}): "+(' // '.join(x[:200] for x in wide(o)[:4]) or 'no FAIL line'))
for q,d in D.items():
    rs=res[q]; base=[o for o in rs if o['id'].endswith('_base')]; own=[o for o in rs if not o['id'].endswith('_base')]
    bb=collections.defaultdict(list)
    for b in base: bb[b['suite']].append(b)
    by=collections.OrderedDict()
    for o in own: by.setdefault(o['suite'],[]).append(o)
    v2=lambda v:[o for o in v if not (o['rc'] in(-9,137) and any(not bad(x) for x in v))]
    red=[s for s,v in by.items() if any(bad(o) for o in v2(v)) and not (d.get('lastcounts') and not bad(v[-1]))]; green=[s for s in by if s not in red]
    st='FINAL' if left[q]==0 else f'in work, {left[q]} to go'
    out=[f'# RES {q}'+(' (FINAL)' if left[q]==0 else ''),f'- **{st}**, GT7, {now}. {d["what"]}','- Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME per run, up to 3 jobs beside; extensions built from the branch\'s own sources.',f'- **{len(green)+d.get("oldgreen",0)} green, {len(red)} red.** SCRIPT ERROR lines: {sum(o["se"] for o in own)}. Orphan or leak lines: {sum(1 for o in own if o["orph"])} suites.']
    p=f'{R}/notes/{q}.md'
    if os.path.exists(p): out+=['',open(p).read().rstrip()]
    tl=[]
    for f in sorted(glob.glob(f"{R}/jobs/*.run")+glob.glob(f"{R}/jobs/*.done")):
        try: j=json.load(open(f))
        except Exception: continue
        if j['req']!=q or '/tools/' not in str(j.get('script','')): continue
        try: L=open(f"{R}/logs/{j['id']}.log",errors='replace').read().splitlines()
        except Exception: continue
        T=[l[:300] for l in L if l.startswith(('TABLE','ROOST','SUMS'))]; U=[l[:300] for l in L if l.startswith('DUEL')]
        tl+=['',f"`{j['suite']}`"+(' (still running)' if f.endswith('.run') else ''),'```',*T,*(['',*U] if f.endswith('.done') else []),'```']
    for su in d.get('quote',[]):          # suites whose every row the lane asks for
        for o in [x for x in rs if x['suite']==su]:
            try: L=open(f"{R}/logs/{o['id']}.log",errors='replace').read().splitlines()
            except Exception: continue
            L=[l.rstrip()[:4000] for l in L if l.strip() and not l.startswith(('Godot Engine','WARNING','   at:'))]
            tl+=['',f"`{su}`{' (base)' if o['id'].endswith('_base') else ''}, every line:",'```',*L[:2500],'```']
    if tl: out+=['','## Lines asked for']+tl
    out+=['','## Red']
    for s in red:
        for o in by[s]:
            out.append(f"- `{s}`{sh(o,d)} rc {o['rc']}{' (guard: cut for time)' if o['rc']==124 else ' (killed, memory?)' if o['rc'] in(137,-9) else ''}, {o['secs']} s, {o['se']} SCRIPT ERROR, peak {o['peak']} MB, {'alone' if o['alone'] else str(o['beside'])+' beside at start'}"+('' if bad(o) else ' **green this time**'))
            if bad(o):
                out+=['    - '+l.replace('/home/user/w/','') for l in wide(o)] or ['    - no FAIL line; last lines:']+['    - '+l.replace('/home/user/w/','') for l in o['tail']]
        if d.get('base'): out.append(f"    - {d['base']}: "+('; '.join(vd(b)+f" {b['secs']} s" for b in bb[s]) if bb[s] else 'still to run'))
    if not red: out.append('none')
    TS=json.load(open(R+'/shas.json')); out+=['','## Green','| suite | commit | verdict | s | peak GB | orphan or leak lines |','|---|---|---|---|---|---|']
    out+=[f"| {s.replace(":"," -- ")} | {TS.get(by[s][-1]['tree'],'?')} | pass | {by[s][-1]['secs']} | {by[s][-1]['peak']/1000:.1f} | {'yes' if any(o['orph'] for o in by[s]) else '0'} |" for s in green] or ['none yet']
    if d.get('tail'): out+=['',d['tail']]
    t='\n'.join(out)+'\n'; pt=f'{H}/gate/RES_{q}.md'      # never a half page on a full disk: written beside, read back, then put in place
    if os.path.exists(pt):      # nothing new but the clock: the page keeps its time
        ts=r'GT7, \d{4}-\d\d-\d\d \d\d:\d\d UTC'; old=open(pt).read(); m=re.search(ts,old)
        if m and re.sub(ts,'',old,count=1)==re.sub(ts,'',t,count=1):
            if left[q]: status.append(f'{q}: {len(green)} green, {len(red)} red, {left[q]} to go')
            continue
    open(R+'/page.%d.tmp'%os.getpid(),'w').write(t)
    if os.path.getsize(R+'/page.%d.tmp'%os.getpid())==len(t.encode()): os.replace(R+'/page.%d.tmp'%os.getpid(),pt)
    if left[q]: status.append(f'{q}: {len(green)} green, {len(red)} red, {left[q]} to go')
open(R+'/status.txt','w').write('; '.join(status) or 'queue empty')
