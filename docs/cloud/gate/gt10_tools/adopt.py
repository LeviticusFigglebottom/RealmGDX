"""adopt.py PID 'job id' ...: games whose runner is gone. Verdict from the log's own summary; none there = no row, it runs again"""
import sys,time,json,os,re,threading,subprocess
sys.path.insert(0,'/home/user/gt10'); import runner
H=runner.H
def one(pid,i):
    peak=0; t0=time.time()-int(subprocess.run(['ps','-o','etimes=','-p',pid],capture_output=True,text=True).stdout or 0)
    while os.path.exists('/proc/'+pid):
        r=subprocess.run(['ps','-o','rss=','-p',pid],capture_output=True,text=True).stdout.strip(); peak=max(peak,int(r or 0)); time.sleep(2)
    out=H+'/logs/%s.log'%re.sub(r'[^\w.=-]+','_',i)[:180]; L=runner.lines(out); killed=pid in runner.oomkilled()
    su=[l for l in L if re.search(r'\d+ ?/ ?\d+ passed|SUMMARY|TOTAL|passed,? \d+|: PASS\b|checks|every script|loads|\d+ FAILED|FAILED \(',l,re.I)]
    fail=[l for l in L if re.match(r'\s*\[?FAIL|CHECK FAIL|SCRIPT ERROR:',l)]
    if killed or not su: runner.log('OOM during' if killed else 'no summary of',i,'rc ? - run again'); return
    rc=1 if fail else 0; print('summary',i,rc,su[-1][:160],flush=True)
    j=[x for x in runner.rd(H+'/jobs.jsonl') if x['id']==i][0]
    with open(H+'/results.jsonl','a') as f: f.write(json.dumps(dict(id=i,t0=t0,rc=rc,secs=round(time.time()-t0),cut=False,peak=round(peak/1e6,1),log=out,fps=''))+'\n')
    runner.log('done',i,'rc',rc,round(time.time()-t0),'s peak',round(peak/1e6,1),'(adopted: verdict from its summary)')
    if j.get('redo') and rc:
        k=dict(j); k.pop('redo'); k['env']='REALM_REGION=0'; k['tag']='REALM_REGION=0'; k['id']='|'.join([j['req'],j['commit'][:8],j['suite'],j.get('args',''),k['tag']])
        open(H+'/jobs.jsonl','a').write(json.dumps(k)+'\n')
    runner.render(j['req'])
a=sys.argv[1:]; T=[threading.Thread(target=one,args=(a[n],a[n+1])) for n in range(0,len(a),2)]; [t.start() for t in T]; [t.join() for t in T]
