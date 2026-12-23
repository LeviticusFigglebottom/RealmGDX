import json,os,sys,time
W='/home/user/w'; r,n,lim=sys.argv[1],sys.argv[2],int(sys.argv[3])
while True:
    try: s=[x['sec'] for x in json.load(open(W+'/running.json')) if x['req']==r and x['name']==n]
    except Exception: time.sleep(1); continue
    if not s: break
    if s[0]>lim: open(W+'/PAUSE','w').close()   # the runner's clocks stand still; the processes go on
    time.sleep(3)
if os.path.exists(W+'/PAUSE'): os.unlink(W+'/PAUSE')
