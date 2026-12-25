"""move.py REQ_gt5 NEWSHA "why" : waiting (not running) rows of a request go on on another commit"""
import sys,json,glob,os,re,subprocess
r,c,why=sys.argv[1:4]; c=subprocess.check_output(['git','-C','/home/user/RealmGDX','rev-parse',c],text=True).strip()
run=subprocess.run(['pgrep','-fa','--','headless --path game --script'],capture_output=True,text=True).stdout; mv=[]
for f in glob.glob(f'/home/user/gt/q/*_{r}__*.json'):
    j=json.load(open(f)); s=re.search(r'res://\S+(?: -- \S+)?',j['cmd'])
    if s and s[0] in run or j['commit']==c: continue
    j['commit']=c; json.dump(j,open(f,'w')); mv.append(j['name'])
subprocess.call(['/home/user/gt/note.sh',r,f"From here on these rows run on {c[:8]} ({why}): {', '.join(sorted(mv))}."],stderr=subprocess.DEVNULL); print(len(mv),'moved')
