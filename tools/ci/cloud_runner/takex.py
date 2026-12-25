#!/usr/bin/env python3
"""takex.py REQ PRIO : claims a request whose suites carry (args: ...) or (env K=V ...), and queues them"""
import sys,re,json,subprocess,datetime,os
H='/home/user/gt6/';R,P=sys.argv[1],int(sys.argv[2]); q=open('/home/user/hub/docs/cloud/gate/REQ_%s.md'%R).read()
B=re.search(r'^- branch: (\S+)',q,re.M)[1]; c=re.search(r'^- commit: .*?([0-9a-f]{9,40})',q,re.M)[1]
if subprocess.run([H+'claim.sh',R]).returncode: sys.exit(1)
g=['git','-C','/home/user/RealmGDX']; subprocess.run(g+['fetch','-q','origin',B],check=True)
C=subprocess.run(g+['rev-parse',c],capture_output=True,text=True,check=True).stdout.strip()
w='/home/user/w/'+C[:8]
if not os.path.isdir(w): subprocess.run(g+['worktree','add','--detach',w,C],capture_output=True,check=True)
now=datetime.datetime.utcnow(); open(H+'notes/%s.md'%R,'w').write('Taken by GT6 whole, %s UTC.\n'%now.strftime('%d %B %H:%M'))
out=[]
for m in re.finditer(r'(test_\w+)((?:\s+with(?:\s+[A-Z_]+=\S+)+)?(?:\s*\([^)]*\))?)',re.search(r'^- suites: (.*)$',q,re.M)[1]):
    x=m[2]; k=dict(req=R,branch=B,commit=C,prio=P,suite=m[1],args='',tag='',since=now.strftime('%Y-%m-%d %H:%M UTC'))
    a=re.search(r'args: ([^)]*)',x); e=re.search(r'env ([^)]*)',x)
    if a: k['args']=a[1].strip()
    v=dict(t.split('=',1) for t in re.findall(r'\b[A-Z_]+=[\w,.:-]+',x))      # `with SEED=2 REALM_COUNTRY=3`, `(SEEDS=1,2,3; ...)`
    if v: k['env']=v; k['tag']='_'.join('%s_%s'%(a_.lower(),b_.replace(',','_')) for a_,b_ in v.items())[:60]
    if re.search('print all lines|the same',x): k['show']='.'
    if e: k.setdefault('env',{}).update(t.split('=',1) for t in e[1].split() if '=' in t); k['tag']=''
    if m[1]=='test_place_bodies_stand': k.setdefault('env',{})['REALM_REGION']='1'; k.update(timeout=3000,mem=4.5)
    k['id']='|'.join([R,C[:8],k['suite'],k['args'],k['tag']]); out.append(json.dumps(k)+'\n'); print(k['suite'],k['args'],k.get('env',''))
open(H+'jobs.jsonl','a').writelines(out); subprocess.run(['python3',H+'runner.py',R])
