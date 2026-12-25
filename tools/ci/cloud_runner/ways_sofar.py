import json,glob,os,subprocess,sys
P='/home/user/gt6/ways/';o,n={},{}
for d in sorted(glob.glob(P+'w_*')):
    for side,t in(('old',o),('new',n)):
        f=f'{d}/{side}.json'
        if os.path.exists(f):
            try: t.update(json.load(open(f)))
            except Exception: pass
k=sorted(set(o)&set(n),key=int) if len(sys.argv)<2 else sorted(set(o)|set(n),key=int)
json.dump({x:o[x] for x in k if x in o},open(P+'old.json','w'));json.dump({x:n[x] for x in k if x in n},open(P+'new.json','w'))
print('journeys on both sides:',', '.join(k)); sys.stdout.flush()
sys.exit(subprocess.run(['python3','/home/user/w/26718368/tools/save_audit/released/compare_countries.py',P+'old.json',P+'new.json']).returncode)
