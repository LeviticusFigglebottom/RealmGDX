import json,re,glob,os,collections
H='/home/user/gt6/';pk=collections.defaultdict(float)
for f in glob.glob('/home/user/hub/docs/cloud/gate/RES_1225*'):
    for l in open(f,errors='replace'):
        m=re.match(r'\| `?(test_\w+)',l)
        if m:
            for x in re.finditer(r'\| *(\d{1,4}) *\| *(\d{1,2}\.\d) *\|',l): pk[m[1]]=max(pk[m[1]],float(x[2]))
for l in open(H+'results.jsonl'):
    r=json.loads(l)
    if r['id'].startswith('1225') and r.get('peak'): pk[r['id'].split('|')[2]]=max(pk[r['id'].split('|')[2]],r['peak'])
p=H+'state/mem.json';m=json.load(open(p));dn={json.loads(l)['id'] for l in open(H+'results.jsonl')};out=[]
for j in map(json.loads,open(H+'jobs.jsonl')):
    s=j['suite']
    if j['id'] in dn or 'z-b9' not in j['req']: continue
    old=m.get(s); m[s]=max(old if old and old>5 else 0,pk[s]) if s in pk else max(old or 0,5.0); out.append((s,old,m[s],s in pk))
json.dump(m,open(p+'.t','w'));os.replace(p+'.t',p); print(len(out),sum(o[3] for o in out)); print(out)
