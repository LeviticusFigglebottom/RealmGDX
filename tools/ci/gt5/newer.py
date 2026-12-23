"""newer.py OLDREQ NEWSHA dropped,suites answered-in : the open rows of a request run on a newer commit"""
import sys,json,glob,os,subprocess
r,c,drop,where=sys.argv[1:5]; c=subprocess.check_output(['git','-C','/home/user/RealmGDX','rev-parse',c],text=True).strip(); drop=[x for x in drop.split(',') if x]
old=None
for f in glob.glob(f'/home/user/gt/q/*_{r}__*.json')+glob.glob(f'/home/user/gt/hold/*_{r}__*.json'):
    j=json.load(open(f)); old=j['commit']
    if j['name'] in drop: os.remove(f)
    else: j['commit']=c; json.dump(j,open(f,'w'))
p=f'/home/user/hub/docs/cloud/gate/RES_{r}.md'; s=open(p).read(); n=0
for d in drop:
    n+=1; s=s.replace(d+', ','',1) if d+', ' in s else s.replace(', '+d,'',1)
import re
s=re.sub(r'(; \d+ of )(\d+)\)',lambda m:f'{m[1]}{int(m[2])-n})',s,1); s=s.replace(f'@ {old[:8]}',f'@ {c[:8]} (the newest commit; rows before {now if False else "this"} change, if any, ran on {old[:8]})',1)
s=s.rstrip('\n')+('' if '\n## Notes' in s else '\n\n## Notes')+f"\n- {', '.join(drop)}: answered on the same commit in RES_{where}.\n"; open(p,'w').write(s)
subprocess.call(['/home/user/gt/push.sh',f'GT5: {r} goes on on {c[:8]}',f'docs/cloud/gate/RES_{r}.md'],stderr=subprocess.DEVNULL)
