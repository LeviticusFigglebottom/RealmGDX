import os,sys,time,subprocess,re,fcntl; sys.path.insert(0,'/home/user/gt10')
import runner
def planned():
    """GB the running suites will grow to, by what is known of each"""
    o=subprocess.run(['ps','-eo','args='],capture_output=True,text=True).stdout
    return sum(runner.need({'suite':m}) for l in o.splitlines() if l.startswith(runner.G) for m in re.findall(r'--script res://\S*?([^/ ]+)\.gd',l))
one=open('/home/user/gt10/state/prefetch.lock','w'); fcntl.flock(one,fcntl.LOCK_EX)      # one import at a time
for c in sys.argv[1:]:
    t=time.time()
    mark='/home/user/gt10/state/prepping_'+c[:8]
    while not os.path.exists('/home/user/gt10/state/ready_'+c[:8]) and time.time()-t<3600:
        if planned()>9.3 or runner.availgb()<5.2 or os.path.exists('/home/user/gt10/state/alone'): time.sleep(4); continue
        open(mark,'w').close(); time.sleep(12)          # the runner sees the mark; a game it began in the same moment is seen here
        if planned()<=9.3 and runner.availgb()>=5.2: break
        os.path.exists(mark) and os.remove(mark)
    print(c[:8],runner.prep(c)[0],flush=True)
