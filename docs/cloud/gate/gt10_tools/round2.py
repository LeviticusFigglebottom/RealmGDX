#!/usr/bin/env python3
"""round2.py [minutes]: round-two requests with suites nobody has named or answered, older than that"""
import subprocess,re,sys,time,calendar
g=lambda *a: subprocess.run(['git','-C','/home/user/RealmGDX',*a],capture_output=True,text=True).stdout
H='origin/claude/cloud-hub'; ALL='all' in sys.argv; N=[a for a in sys.argv[1:] if a.isdigit()]; W=int(N[0]) if N else 20; HEAD={}; NEW=set()
T=g('ls-tree','--name-only',H,'docs/cloud/gate/').split(); seen={}
B=re.compile(r'prod-ui-r29-second|prod-people-|prod-nature-r29|prod-weapons-(grace|round2)|cloud-n-r29')
Y=time.gmtime().tm_year
for t in sorted(T,reverse=True):
    m=re.search(r'REQ_(12(?:29|30|31))_(\d{6})_(.*)\.md',t)
    if not m or (m[1]=='1229' and m[2]<'225000'): continue
    q=g('show',H+':'+t); br=(re.search(r'branch: (\S+)',q) or ['','?'])[1]
    if (not ALL and not B.search(br)) or 'WITHDRAWN' in q: continue
    if (br,m[3]) in NEW: continue      # a newer request of this lane on this branch stands
    NEW.add((br,m[3]))
    if br not in HEAD: HEAD[br]=(g('ls-remote','origin',br).split() or [''])[0]
    moved='' if HEAD[br]==(re.search(r'commit: (\S+)',q) or ['',''])[1] else ' (branch has moved on)'
    c=(re.search(r'commit: (\S+)',q) or ['','?'])[1]
    n=f'{m[1]}_{m[2]}_{m[3]}'; age=(time.time()-calendar.timegm(time.strptime(f'{Y}{m[1]}{m[2]}','%Y%m%d%H%M%S')))/60
    s=list(dict.fromkeys(re.findall(r'\btest_\w+',(re.search(r'suites:(.*)',q) or ['',''])[1])))
    v=' '.join(g('show',H+':'+x) for x in T if f'RES_{n}' in x)
    o=[x for x in s if x not in v]; o=[] if re.search(r'all of it|: all\b',v) else o
    if o and age>=W and not (ALL and moved): print(f"{n} [{br} {c}{moved}] {age:.0f} min, {len(o)} of {len(s)} open: {' '.join(o)}")
