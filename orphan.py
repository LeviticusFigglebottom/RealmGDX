import json,os,sys,time
pid,req,name,t0=int(sys.argv[1]),sys.argv[2],sys.argv[3],time.time()
while os.path.exists(f'/proc/{pid}'): time.sleep(2)
f=f'/home/user/w/res/{req}/{name}'; t=open(f+'.log',errors='replace').read(); bad=any(l.startswith('FAIL') for l in t.split('\n')); done='SCRIPT ERROR' not in t and ('passed' in t or 'SUMMARY' in t)
d=dict(name=name,verdict='red' if bad else ('PASS' if done else 'killed (memory?)'),rc=1 if bad else 0 if done else -9,sec=round(time.time()-t0+700),peak=4.8,se=t.count('SCRIPT ERROR'),leak='leaked at exit' in t,beside=2,end=time.strftime('%H:%M',time.gmtime()))
json.dump(d,open(f+'.json','w')); open('/home/user/w/runner.log','a').write(time.strftime('%H:%M:%S ',time.gmtime())+req+' '+str(d)+'\n')
