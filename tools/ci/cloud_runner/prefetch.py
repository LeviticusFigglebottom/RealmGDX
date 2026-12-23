import sys,time,subprocess,re,fcntl; sys.path.insert(0,'/home/user/gt6')
import runner
def planned():
    """GB the running suites will grow to, by what is known of each"""
    o=subprocess.run(['ps','-eo','args='],capture_output=True,text=True).stdout
    return sum(runner.need({'suite':m}) for l in o.splitlines() if l.startswith(runner.G) for m in re.findall(r'--script res://\S*?([^/ ]+)\.gd',l))
one=open('/home/user/gt6/state/prefetch.lock','w'); fcntl.flock(one,fcntl.LOCK_EX)      # one import at a time
for c in sys.argv[1:]:
    t=time.time()
    while (planned()>9.4 or runner.availgb()<4) and time.time()-t<900: time.sleep(4)
    print(c[:8],runner.prep(c)[0],flush=True)
