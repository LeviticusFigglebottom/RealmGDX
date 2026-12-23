import json,glob,os,re
W='/home/user/w'; R='1223_155637_one-playtest3_b'
rows=[]
for l in open(W+'/core_new.txt'):
    m=re.match(r'(PY|GODOT\S*)\s+(.+?)(?:\s{2,}|\s+(?=res://))(\S.*)$',l)
    if m: rows.append((m[2],m[1],m[3]))
names=[r[0] for r in rows]; i0=names.index('test_sk_might'); i1=names.index('test_wild_scenic'); mine=names[i0:i1+1]
print(len(mine),'rows are mine, new list',i0+1,'to',i1+1)
res={}
for f in glob.glob(f'{W}/res/{R}/*.json'):
    d=json.load(open(f)); res.setdefault(d['name'].split('.')[0],[]).append((d['name'],d['verdict']))
for f in glob.glob(f'{W}/q/*{R}__*'): os.remove(f)
lab=lambda n: re.sub(r'[^\w.-]+','_',n)
again={'test_wide_bodies','test_fix_companions','test_n_fights_e2e','test_n_battle_rest_e2e','test_db_bosses_unit'}
c=0;done=[]
for k,(n,kind,pay) in enumerate(rows[i0:i1+1]):
    v=res.get(lab(n)); 
    if v and any(x[1]=='PASS' for x in v): done.append(n); 
    if v and any(x[1]=='PASS' for x in v) and n not in again: continue
    cmd=('exec python3 '+pay) if kind=='PY' else 'exec $G --headless --path game --script '+pay
    json.dump(dict(req=R,name=lab(n)+'.on_c6f5dee3',wt=W+'/pt3b',cmd=cmd,guard=1800,mem=0.3 if kind=='PY' else 3.3),open(f'{W}/q/03_{R}__{k:03d}_{lab(n)}.json','w')); c+=1
print(c,'queued; mine already green:',done)
print('green beyond my part:',', '.join(sorted(x[0] for n,v in res.items() if n not in map(lab,mine) for x in v if x[1]=='PASS')))
print('red beyond:',', '.join(sorted(x[0] for n,v in res.items() if n not in map(lab,mine) for x in v if x[1]!='PASS')))
