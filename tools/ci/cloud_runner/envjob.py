# envjob.py REQSUBSTR "A=1 B=2": the waiting godot jobs of a request run with these variables set
import sys,json,glob
for f in glob.glob('/home/user/gt7/jobs/*'+sys.argv[1]+'*.json'):
    j=json.load(open(f))
    if j['kind']!='godot': continue
    j.update(kind='sh',script=f"{sys.argv[2]} exec $GODOT --headless {' '.join(j.get('pre',[]))} --path game --script {j['script']}"+(' -- '+' '.join(j['args']) if j.get('args') else ''),suite=j['suite']+(' ' if ':' in j['suite'] else ':')+sys.argv[2]); json.dump(j,open(f,'w')); print(j['suite'])
