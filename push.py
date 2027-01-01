#!/usr/bin/env python3
"""push.py : every 60 s write RES files for requests named in reqs.json {req:{branch,commit,file,head}} whose results changed; push."""
import json,glob,subprocess,time,os

W='/home/user/w'; seen={}; hb=float(open(W+'/hb').read()) if os.path.exists(W+'/hb') else time.time()
def load(p):
    for _ in range(40):
        try: return json.load(open(p))
        except ValueError: time.sleep(.25)      # caught while it was being written
    return json.load(open(p))
START=time.time(); OLD=float(os.environ.get('PUSH_SINCE','0'))
for r in load(W+'/reqs.json'):                  # what was pushed before a restart is not pushed again
    done=glob.glob(f'{W}/res/{r}/*.json'); nt=f'{W}/res/{r}/NOTE.md'; m=[os.path.getmtime(x) for x in done+([nt] if os.path.exists(nt) else [])]
    if m and max(m)<OLD: seen[r]=(len(done),os.path.getmtime(nt) if os.path.exists(nt) else 0,0)
while True:
    R=load(W+'/reqs.json'); files=[]; names=[]
    for r,i in R.items():
        done=[f for f in glob.glob(f'{W}/res/{r}/*.json')]
        nt=f'{W}/res/{r}/NOTE.md'; rows=[l for f in sorted(glob.glob(f'{W}/res/{r}/*.log')) for l in open(f,errors='replace') if l.startswith('BOT_ROW ') or l.startswith('PLAY_ROW ')] if i.get('rows') else []; key=(len(done),os.path.getmtime(nt) if os.path.exists(nt) else 0,len(rows)//12)
        if (not done and not rows) or key==seen.get(r): continue
        q=len(glob.glob(f'{W}/q/*_{r}__*.json')+glob.glob(f'{W}/q_hold/k/*_{r}__*.json')); run=[x['name'] for x in load(W+'/running.json') if x['req']==r]+['direct']*max(0,i.get('direct',0)-len(done))
        # big lists push at most every ten minutes
        if q+len(run)>60 and time.time()-i.get('_t',seen.get(r+'_t',0))<240: continue
        t=subprocess.run(['python3',W+'/table.py',r],capture_output=True,text=True).stdout
        st='FINAL' if q+len(run)==0 else f'part, {q+len(run)} to come'
        f=i.get('file',f'docs/cloud/gate/RES_{r}.md'); p=f'{W}/stage/{f}'; os.makedirs(os.path.dirname(p),exist_ok=True); keep=''
        if i.get('keep'): keep='\n\n## From the earlier sessions\n\n'+open(i['keep']).read().rstrip()+'\n'
        todo=sorted(set(run+[load(x)['name'] for x in glob.glob(f'{W}/q/*_{r}__*.json')+glob.glob(f'{W}/q_hold/k/*_{r}__*.json') if os.path.exists(x)])-{'direct'}); held=('**Still GT3\'s, running or waiting: '+', '.join(todo)+'.** Whoever takes one of these: name it in your RES file, and it leaves this list.\n\n') if todo else ''
        note=held+(open(f'{W}/res/{r}/NOTE.md').read()+'\n' if os.path.exists(f'{W}/res/{r}/NOTE.md') else '')
        open(p,'w').write(f"# Result {r} ({st}, {time.strftime('%H:%M',time.gmtime())} UTC, by GT3)\n- branch: {i['branch']} @ {i['commit'][:9]}; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside\n\n{note}"+t+keep)
        
        if rows:
            rf=f'docs/cloud/gate/rows/{r}.jsonl'; os.makedirs(f'{W}/stage/docs/cloud/gate/rows',exist_ok=True)
            open(f'{W}/stage/{rf}','w').writelines(l.split(' ',1)[1] for l in rows); files.append(rf); open(p,'a').write(f'\n{len(rows)} rows in rows/{r}.jsonl\n')
        seen[r]=key; seen[r+'_t']=time.time(); files.append(f); names.append(f'{r} {st}')
    line=''
    if time.time()-hb>1080:
        rr=load(W+'/running.json'); line='heartbeat (running: '+(', '.join(x['req']+' '+x['name'] for x in rr) or 'nothing')+f"; {len(glob.glob(W+'/q/*.json'))} waiting)"; hb=time.time(); open(W+'/hb','w').write(str(hb))
    if files or line:
        o=subprocess.run([W+'/say.sh','GT3: '+('; '.join(names) or 'heartbeat'),line]+files,capture_output=True,text=True); 
        if 'pushed' not in o.stdout:
            for n in names: seen.pop(n.split(' ')[0],None); seen.pop(n.split(' ')[0]+'_t',None)
        print(time.strftime('%H:%M:%S',time.gmtime()),names,o.stdout.strip()[-60:],flush=True)
    time.sleep(45)
