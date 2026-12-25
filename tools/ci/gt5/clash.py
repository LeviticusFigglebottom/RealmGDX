"""clash.py REQ : after a claim: my rows that another runner's RES file named in an EARLIER commit are given back"""
import sys,re,subprocess
r=sys.argv[1]; H='origin/claude/cloud-hub'; g=lambda *a:subprocess.run(['git','-C','/home/user/hub',*a],capture_output=True,text=True).stdout
g('fetch','-q','origin','claude/cloud-hub')
fs=[f for f in g('ls-tree','--name-only',H,'docs/cloud/gate/').split() if f'/RES_{r}' in f]; me=f'docs/cloud/gate/RES_{r}_gt5.md'
order={c:i for i,c in enumerate(reversed(g('log','--format=%H','-n','400',H).split()))}
def named(f): # suite -> order of the first commit whose file names it
    d={}
    for c in reversed(g('log','--format=%H','-n','60',H,'--',f).split()):
        for x in set(re.findall(r'\btest_\w+|\bdata_tools\b|\bcaches\b',g('show',f'{c}:{f}'))): d.setdefault(x,order.get(c,-1))
    return d
mine=named(me); todo=re.search(r'Still to come: (.*)',g('show',f'{H}:{me}')); todo=todo[1].split(', ') if todo else []
give={}
for f in fs:
    if f==me: continue
    o=named(f)
    for x in todo:
        b=re.sub(r'_(lane_\w+|kinds_.*|seeds_.*|set_\d)$','',x); x2=x if x in o else b
        if x2 in o and o[x2]<mine.get(x,10**9): give.setdefault(f.split('_')[-1][:-3].upper(),[]).append(x)
for who,xs in give.items(): subprocess.call(['python3','/home/user/gt/drop.py',r+'_gt5',f"{', '.join(xs)}: {who} claimed them first."]+xs)
print('given back:',give)
