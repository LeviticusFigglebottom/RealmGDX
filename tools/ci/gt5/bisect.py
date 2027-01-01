#!/usr/bin/env python3
"""bisect.py GOOD BAD : walks Z's first-parent joins with the mended copy of test_valley_matters_3; result = is VM22 red?"""
import json,subprocess,sys,time,os,re,glob
R='/home/user/RealmGDX';B='/home/user/gt'
g=lambda *a:subprocess.check_output(['git','-C',R,*a],text=True).strip()
L=g('rev-list','--first-parent','--reverse',f'{sys.argv[1]}..{sys.argv[2]}').split()
base=json.load(open(glob.glob(B+'/done/*valley_matters_3_others_may_speak.json')[0]))
def red(c):
    n='bisect_m3_'+c[:8]; log=f'{B}/logs/bisect__{n}.log'
    if not os.path.exists(log):
        json.dump(dict(req='bisect',branch='z-p4',commit=c,name=n,cmd=base['cmd'],timeout=900,mem=5.0,alone=False,drain=1,post='none'),open(f'{B}/q/00_0_{n}.json','w'))
        while not glob.glob(f'{B}/done/00_0_{n}.json'): time.sleep(5)
    t=open(log,errors='replace').read(); v='FAIL VM22' in t; ok='PASS VM22' in t
    r='red' if v else 'green' if ok else 'unclear'
    open(B+'/logs/bisect.out','a').write(time.strftime('%H:%M ',time.gmtime())+f"{c[:10]} {r} {re.findall('[0-9]+/[0-9]+ passed',t)} {g('log','-1','--format=%s',c)[:110]}\n"); return r
def walk(good,bad):
    L=g('rev-list','--first-parent','--reverse',f'{good}..{bad}').split(); lo,hi=-1,len(L)-1
    while hi-lo>1:
        m=(lo+hi)//2; r=red(L[m])
        if r=='unclear': sys.exit('unclear '+L[m])
        if r=='red': hi=m
        else: lo=m
    open(B+'/logs/bisect.out','a').write(f"FIRST RED {L[hi][:10]} {g('log','-1','--format=%ci %s',L[hi])}\n")
S=g('rev-parse','3943475b85'); P=g('rev-parse','3943475b85^1')
if red(S)=='red':
    if red(P)=='green': open(B+'/logs/bisect.out','a').write('FIRST RED '+S[:10]+' '+g('log','-1','--format=%ci %s',S)+'\n')
    else: walk(sys.argv[1],P)
else: walk(S,sys.argv[2])
