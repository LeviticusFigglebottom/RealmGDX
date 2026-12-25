import json,glob,subprocess,collections
W='/home/user/w'; g=collections.defaultdict(set)
for f in glob.glob(W+'/q/*.json'):
    d=json.load(open(f)); 
    if not d['wt'].endswith('ride2'): g[d['wt']].add(d['name'].split('.')[0])
for wt,s in g.items():
    r=subprocess.run(['python3',W+'/hub/docs/cloud/gate/seen.py','--repo',wt,*sorted(s)],capture_output=True,text=True); print('==',wt.split('/')[-1]); print('\n'.join(l[:230] for l in (r.stdout or r.stderr[:300]).splitlines()))
