#!/usr/bin/env python3
# corepart.py REQ TREE BASE PRIO rows... | "k/n": jobs for rows of the core list, as the CI runs them; memory and time from every table on the hub
import sys,re,json,glob,os,statistics as st
R='/home/user/gt7';W='/home/user/w'
req,tree,base,prio,sel=sys.argv[1:6]
rows=[]
for l in open('/home/user/logs/core_full.txt'):
    p=l.split(None,2)
    if len(p)==3 and p[0]=='GODOT/core': rows.append(('g',p[1],p[2].strip()))
    elif p and p[0]=='PY':
        m=re.match(r'PY\s+(.*?)\s{2,}-I -B (.*)',l); rows.append(('p',m[1].split()[0],m[2].strip()))
k,n=map(int,sel.split('/')); mine=rows[k-1::n]
gb={};sec={}
for f in glob.glob('/home/user/hub/docs/cloud/gate/RES_12*.md'):
    for l in open(f,errors='replace'):
        m=re.match(r'\| *`?(test_\w+)',l)
        if not m: continue
        c=[x.strip() for x in l.strip().strip('|').split('|')][1:]
        g=[float(x) for x in c if re.fullmatch(r'\d\.\d',x) and 2.5<=float(x)<=9.9]; s=[int(x) for x in c if re.fullmatch(r'\d{2,4}',x) and x!='1414']
        if g: gb.setdefault(m[1],[]).append(g[0])
        if s: sec.setdefault(m[1],[]).append(s[0])
out=open(R+'/results.jsonl','a'); tot=0; un=0
for i,(kd,name,pl) in enumerate(mine):
    j=dict(req=req,tree=tree,suite=name,prio=prio,base=None,core=1,cbase=base,guard=1800,args=[],kind='godot',script=pl)
    if kd=='p': j.update(kind='py',args=pl.split(),script='')
    else:
        src=open(f'{W}/{tree}/game/'+pl[6:]).read(); hd=[l for l in src.splitlines()[:80] if l.startswith('##') and os.path.basename(pl) in l]
        m=re.search(r'--fixed-fps +(\d+)',' '.join(hd))
        if m: j['pre']=['--fixed-fps',m[1]]
    p=max(gb[name][-6:])*1000 if name in gb else (400 if kd=='p' else 4900); s=st.median(sec[name]) if name in sec else 200
    un+=name not in gb; tot+=s; j['est']=s
    if s>1000: j['guard']=3000
    out.write(json.dumps(dict(id='seed_c',req='seed',tree='-',suite=name,rc=0,secs=0,se=0,fails=[],nfails=0,summ=[],orph=[],peak=int(p),beside=0,end='',tail=[],alone=False))+'\n')
    j['id']=re.sub(r'\W','_',f'core5_{name}')
    json.dump(j,open(f'{R}/jobs/{prio}_{i:03d}_{j["id"]}.json','w'))
print(len(rows),len(mine),'rows; seconds in all',tot,'never measured',un)
print(' '.join(m[1] for m in mine))
