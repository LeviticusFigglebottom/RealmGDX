#!/usr/bin/env python3
"""take.py REQNAME prio [--res NAME] [--suites "a b"] [--note TEXT] [--part TEXT] [--alone]: claim a request and queue it."""
import argparse,json,os,re,subprocess
W='/home/user/w';R='/home/user/RealmGDX';H=W+'/hub/docs/cloud/gate/'
a=argparse.ArgumentParser();a.add_argument('req');a.add_argument('prio',type=float)
for o in('--res','--suites','--note','--part','--sha'):a.add_argument(o)
a.add_argument('--limit',type=int,default=3600);a=a.parse_args()
subprocess.run(['git','-C',R,'fetch','-q','origin'])
t=subprocess.run(['git','-C',R,'show',f'origin/claude/cloud-hub:docs/cloud/gate/REQ_{a.req}.md'],capture_output=True,text=True,check=True).stdout
n=a.res or a.req+'_gt4'
named=set()
whole=[]
for f in subprocess.run(['git','-C',R,'ls-tree','--name-only','origin/claude/cloud-hub','docs/cloud/gate/'],capture_output=True,text=True).stdout.split():
    if '/RES_'+a.req in f and not f.endswith('_gt4.md'): named|=set(re.findall(r'\btest_\w+',re.sub(r'(?m)(FREE|Free|free:|are free).*','',subprocess.run(['git','-C',R,'show','origin/claude/cloud-hub:'+f],capture_output=True,text=True).stdout)))
if subprocess.run(['git','-C',R,'cat-file','-e',f'origin/claude/cloud-hub:docs/cloud/gate/RES_{n}.md'],stderr=subprocess.DEVNULL).returncode==0: raise SystemExit('already claimed: '+n)
for f in subprocess.run(['git','-C',R,'ls-tree','--name-only','origin/claude/cloud-hub','docs/cloud/gate/'],capture_output=True,text=True).stdout.split():
    if '/RES_'+a.req in f and not f.endswith('_gt4.md'):
        x=subprocess.run(['git','-C',R,'show','origin/claude/cloud-hub:'+f],capture_output=True,text=True).stdout
        if re.search(r'(?i)taken by',x) and not re.search(r'\btest_\w+',x): whole.append(f)
if whole and not a.res: raise SystemExit('taken whole by '+' '.join(whole)+' (--res to take it all the same)')
br=re.search(r'branch: (\S+)',t)[1]; sha=a.sha or re.search(r'commit: ([0-9a-f]+)',t)[1]
if a.sha is None:
    head=subprocess.run(['git','-C',R,'rev-parse','origin/'+br],capture_output=True,text=True).stdout.strip()
    if head!=sha: print('NOTE head of',br,'is',head[:9],'not',sha[:9])
su=(a.suites if a.suites else re.search(r'suites: (.*)',t)[1]).replace(',',' ').split()
if set(su)&named and os.environ.get('TAKEOVER'): print('TAKEN OVER from others:',*sorted(set(su)&named)); named=set()      # TAKEOVER=1: by the lead's word only
if set(su)&named: print('LEFT OUT, named by others:',*sorted(set(su)&named)); su=[x for x in su if x not in named]
if not su: raise SystemExit('nothing free')
tree=sha[:8]
if not os.path.isdir(f'{W}/{tree}'): subprocess.run(['git','-C',R,'worktree','add','-q','--detach',f'{W}/{tree}',sha],check=True)
json.dump(dict(name=n,branch=br,tree=tree),open(f'{W}/req/{n}.json','w'))
if a.note: open(f'{W}/req/{n}.note','w').write(a.note)
open(H+f'RES_{n}.md','w').write(f"# Result {n} (part)\n- branch: {br} @ {tree}\n- taken by GT4: {', '.join(su)}. What is not named here is not mine, {subprocess.run(['date','-u','+%H:%M'],capture_output=True,text=True).stdout.strip()} UTC\n")
o=subprocess.run([W+'/bin/hub','GT4 takes '+n,f'docs/cloud/gate/RES_{n}.md'],capture_output=True,text=True).stdout; print(o)
if 'pushed' not in o: print('claim slow to push')
def job(i,s):
    j=dict(req=n,tree=tree,suite=s,label=s,prio=a.prio+i/1000,limit=a.limit); m=re.fullmatch(r'(test_ways_ridden)_set_(\d)',s)
    if m: j.update(suite=m[1],args=['set='+m[2]])
    return j
open(W+'/jobs.jsonl','a').write(''.join(json.dumps(job(i,s))+'\n' for i,s in enumerate(su)))
if not os.environ.get("NOIMP") and tree not in open(W+'/tc_queue').read().split(): open(W+'/tc_queue','a').write(tree+'\n')
for s in su:
    if s not in('data_tools','overhaul') and len(subprocess.run(['git','-C',f'{W}/{tree}','ls-files',f'game/**/{s}.gd',f'game/{s}.gd'],capture_output=True,text=True).stdout.split())!=1: print('no single file for',s)
subprocess.run([W+'/bin/sizes.py'],stdout=subprocess.DEVNULL); import time; time.sleep(4); subprocess.run([W+'/bin/show',a.req])
