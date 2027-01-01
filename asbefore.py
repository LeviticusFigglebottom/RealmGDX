#!/usr/bin/env python3
"""asbefore.py : T's "as a player begins" lists (0101_0132xx_t-player-*): a red suite is queued once more with REALM_TEST_AS_BEFORE=1; NOTE.md holds both verdicts and every failing line uncut."""
import glob,json,os,re,time
W='/home/user/w/'
OLD={'test_life_companions','test_magic_on_the_fallen','test_town_dead','test_struck_people'}       # these began on 3260f0880 (tree tpl), the rest runs on eb1142ca4 (tp2)
bad=re.compile(r'(?<!PLANTED )\bFAIL(ED)?\b|SCRIPT ERROR')
def lines(f):
    L=open(f,errors='replace').read().split('\n'); o=[]
    for i,l in enumerate(L):
        if bad.search(l) and not re.search(r'\b0 (FAIL|failed)',l): o.append(l.strip()[:3000]+('   '+L[i+1].strip()[:200] if 'SCRIPT ERROR' in l and i+1<len(L) else ''))
    u=list(dict.fromkeys(o)); return u[:40]+([f'... {len(u)-40} more different lines'] if len(u)>40 else [])
while True:
    for d in glob.glob(W+'res/0101_0132*_t-player-*_gt3')+glob.glob(W+'res/0101_025*_t-player3-*_gt3')+glob.glob(W+'res/0101_04*_t-*_gt3')+glob.glob(W+'res/0101_030100_t-player4-*_gt3')+glob.glob(W+'res/0101_0325*_t-player5-*_gt3'):
        third='-player3-' in d or '0101_04' in d; TR='tp5' if '-player5-' in d else 'tp9' if '_013209_' in d else 'tp4' if '-player4-' in d else 'tp2'
        req=os.path.basename(d); S=[]
        for f in sorted(glob.glob(d+'/*.json')):
            r=json.load(open(f)); n=r['name']
            if '.' in n or n.startswith('MY_'): continue
            if r['verdict']=='PASS' and not r['se']: continue
            b=f'{d}/{n}.before'; log=open(f[:-5]+'.log',errors='replace').read()
            if not third and r['verdict']!='PASS' and not os.path.exists(b+'.json') and not os.path.exists(b+'.log') and not glob.glob(W+f'q*/*{req}__*{n}.before.json'):
                p=os.popen(f"cd {W}{'tpl' if n in OLD and '_0132' in d else TR}/game && find . -name '{n}.gd' -not -path './.godot/*' | head -1").read().strip()[2:]
                ff='--fixed-fps 60 ' if 'fixed-fps 60' in open(f"{W}{'tpl' if n in OLD and '_0132' in d else TR}/game/{p}").read() else ''
                json.dump(dict(req=req,name=n+'.before',wt=W+('tpl' if n in OLD and '_0132' in d else TR),cmd=f'export REALM_TEST_AS_BEFORE=1; echo "REALM_TEST_AS_BEFORE=1"; exec $G --headless {ff}--path game --script res://{p}',guard=2700,mem=round(max(r['peak']+.2,3.5),1)),open(W+f'q/0099_{req}__{n}.before.json','w'))
            s=f"**{n}: {r['verdict']} (exit {r['rc']}, SCRIPT ERROR {r['se']}) as a player begins; " if not third else f"**{n}: {r['verdict']} (exit {r['rc']}, SCRIPT ERROR {r['se']}).** "
            if os.path.exists(b+'.json'):
                q=json.load(open(b+'.json')); s+=f"{q['verdict']} (exit {q['rc']}, SCRIPT ERROR {q['se']}) with REALM_TEST_AS_BEFORE=1.**"
            elif not third: s+=('no second run, the verdict is green.**' if r['verdict']=='PASS' else 'the run with REALM_TEST_AS_BEFORE=1 is next.**')
            s+='\n\n'+('As a player begins:' if not third else 'Every failing line:')+'\n```\n'+'\n'.join(lines(f[:-5]+'.log'))+'\n```\n'
            if os.path.exists(b+'.json'): s+='With REALM_TEST_AS_BEFORE=1:\n```\n'+('\n'.join(lines(b+'.log')) or '(no failing line)')+'\n```\n'
            S.append(s)
        h=open(d+'/HEAD.md').read()+'\n' if os.path.exists(d+'/HEAD.md') else ''
        t=h+'\n'.join(S); p=d+'/NOTE.md'
        if t and (not os.path.exists(p) or open(p).read()!=t): open(p+'.t','w').write(t); os.replace(p+'.t',p)
    time.sleep(10)
