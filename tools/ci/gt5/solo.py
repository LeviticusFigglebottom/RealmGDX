"""solo.py '<json>' : claim jobs with own commands. {req, from, note, jobs:[{name,commit,branch,cmd,...}]}"""
import json,sys,time,subprocess,os
B='/home/user/gt';H='/home/user/hub/docs/cloud/gate'; o=json.loads(sys.argv[1]); R='/home/user/RealmGDX'; J=o['jobs']
for j in J:
    subprocess.call(['git','-C',R,'fetch','-q','origin',j['branch']]); j['commit']=subprocess.check_output(['git','-C',R,'rev-parse',j['commit']],text=True).strip()
    if 'suite' in j:
        p=[f for f in subprocess.check_output(['git','-C',R,'ls-tree','-r','--name-only',j['commit'],'game'],text=True).split() if f.endswith('/'+j['suite']+'.gd')][0]
        j['cmd']='exec $G --headless --path game --script res://'+p[5:]
t=time.strftime('%F %H:%M',time.gmtime()); rel=f"docs/cloud/gate/RES_{o['req']}.md"; assert not os.path.exists(f"{H}/RES_{o['req']}.md")
open(f"{H}/RES_{o['req']}.md",'w').write(f"# Result {o['req']} (partial, {t[-5:]} UTC, by GT5; 0 of {len(J)})\n- taken by GT5, {t} UTC, whole; {o['note']}\n- "+'; '.join(sorted({f"{j['branch']} @ {j['commit'][:8]}" for j in J}))+"; Godot 4.8-beta5 Linux headless (no GPU)\n\n| suite | verdict | seconds | peak GB | SCRIPT ERROR | orphan/leak lines |\n|---|---|---|---|---|---|\n\nStill to come: "+', '.join(j['name'] for j in J)+"\n")
if subprocess.call([B+'/push.sh','GT5: takes '+o['req'],rel]): sys.exit('PUSH FAILED')
for i,j in enumerate(J):
    d=dict(req=o['req'],timeout=2700,mem=5.0,drain=1,lines='.',tool=1); d.update(j); json.dump(d,open(f"{B}/q/{o['prio']}_{int(time.time())}_{i}_{o['req']}__{j['name']}.json",'w'))
