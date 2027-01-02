import re,glob,sys,time,subprocess,os,json
"""take3.py N : the last N of GT3's list that nobody names, into 0101_idle_sk-after-sweep_gt6"""
G='/home/user/hub/docs/cloud/gate/RES_0101_idle_sk-after-sweep_gt%d.md'; R='0101_idle_sk-after-sweep_gt6'; C='070e4a28fa92e4833e1922d8347274d614a642f9'
t=open(G%3).read(); still=re.findall(r'test_\w+',[x for x in t.split('\n') if x.startswith('**Still GT3')][0]); o=set()
for g in (4,5,6,8,9,10):
    if os.path.exists(G%g): o|=set(re.findall(r'test_\w+',open(G%g).read()))
have={os.path.basename(f)[:-3] for f in subprocess.run(['find','/home/user/w/070e4a28/game','-name','test_*.gd'],capture_output=True,text=True).stdout.split()}
s=[x for x in dict.fromkeys(still) if x not in o and x in have][-int(sys.argv[1]):]
p='notes/%s.md'%R; l=open(p).read().split('\n')
l.insert(1,"\n**And %s UTC, the last %d of GT3's new list: %s.**"%(time.strftime('%H:%M',time.gmtime()),len(s),', '.join(s))); open(p,'w').write('\n'.join(l))
print(len(s),subprocess.run(['python3','add.py',R,'claude/cloud-sk-after',C,'60',*s],capture_output=True,text=True).stdout.count('added'))
L=[json.loads(x) for x in open('jobs.jsonl')]
for j in L:
    if 'sweep' in j['req']: j['timeout']=3000
open('jobs.jsonl','w').write(''.join(json.dumps(j)+'\n' for j in L))
subprocess.run(['python3','runner.py',R])
