"""drop.py REQ[_gt5] "text" suite... : take waiting rows out of the queue and of the RES file, with a note"""
import sys,re,time,glob,json,os,subprocess
r,txt,drop=sys.argv[1],sys.argv[2],sys.argv[3:]
for f in glob.glob(f'/home/user/gt/q/*_{r}__*.json'):
    j=json.load(open(f)); m=re.search(r'res://\S+(?: -- \S+)?',j['cmd'])
    if j['name'] in drop:
        if m and subprocess.run(['pgrep','-f','--',m[0]],capture_output=True).returncode==0: print('RUNNING, left alone:',j['name']); drop.remove(j['name']); continue
        os.remove(f)
p=f'/home/user/hub/docs/cloud/gate/RES_{r}.md'; s=open(p).read(); m=re.search(r'Still to come: (.*)',s); L=m[1].split(', '); left=[x for x in L if x not in drop]; n=len(L)-len(left)
s=s.replace(m[0],'Still to come: '+', '.join(left) if left else 'Nothing to come here.')
s=re.sub(r'\((?:partial|final).*?(\d+) of (\d+)\)',lambda k:f"({'partial' if left else 'final'}, {time.strftime('%H:%M',time.gmtime())} UTC, by GT5; {k[1]} of {int(k[2])-n})",s,count=1)
s=s.rstrip('\n')+('\n' if '\n## Notes' in s else '\n\n## Notes\n')+'- '+txt+'\n'; open(p,'w').write(s)
subprocess.call(['/home/user/gt/push.sh','GT5: '+r+': rows left to others',f'docs/cloud/gate/RES_{r}.md'],stderr=subprocess.DEVNULL); print(n,'dropped; left:',left)
