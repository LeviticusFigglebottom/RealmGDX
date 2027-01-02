#!/usr/bin/env python3
"""bisect1.py <tree> <suite> <good> <bad> <text of the red row>: first-parent bisect with the runner; log in bisect_<suite>.log"""
import subprocess,sys,os,time,glob
mem=sys.argv[6] if len(sys.argv)>6 else '5.0'; done=sys.argv[7] if len(sys.argv)>7 else 'SUMMARY'
W='/home/user/w/'; t,s,g,b,txt=sys.argv[1:6]
sh=lambda c:subprocess.run(c,shell=True,capture_output=True,text=True,cwd=W).stdout.strip()
L=sh(f'git -C {t} log --first-parent --reverse --format=%H {g}..{b}').split(); lo,hi=-1,len(L)-1
out=open(W+f'bisect_{s}.log','a')
def say(x): out.write(time.strftime('%H:%M ',time.gmtime())+x+'\n'); out.flush()
say(f'{len(L)} commits')
while hi-lo>1:
    m=(lo+hi)//2; c=L[m]
    while True:
        r=sh(f'./hop.sh {t} {c}')
        if 'REFUSED' not in r and (r or os.path.exists(W+f'tc_{t}.log')): break
        time.sleep(3)
    while not os.path.exists(W+f'tc_{t}.log'): time.sleep(2)
    n=c[:9]; sh(f'python3 add.py 0470 zz_probe {W}{t} "{s}@{mem}#{n}"')
    while not glob.glob(W+f'res/zz_probe/{s}.{n}.json'): time.sleep(2)
    o=open(W+f'res/zz_probe/{s}.{n}.log',errors='replace').read(); bad=any('FAIL' in l and txt in l for l in o.split('\n')); ok=done in o
    say(f'{n} {"RED" if bad else "green" if ok else "NO VERDICT"} [{lo},{hi}]')
    if not ok: L.pop(m); hi-=1; continue
    if bad: hi=m
    else: lo=m
say('FIRST RED: '+sh(f'git -C {t} log -1 --format="%h %ad %s" --date=iso {L[hi]}'))
