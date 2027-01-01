"""clash.py REQ : after a claim: my rows that another runner's page, begun EARLIER than mine, names are given back. One pass over the log."""
import sys,re,subprocess
r=sys.argv[1]; H='origin/claude/cloud-hub'; g=lambda *a:subprocess.run(['git','-C','/home/user/hub',*a],capture_output=True,text=True).stdout
g('fetch','-q','origin','claude/cloud-hub'); D='docs/cloud/gate/'
born={}; n=0
for l in g('log','--since=14 hours ago','--diff-filter=A','--format=C','--name-only',H,'--',D).splitlines():
    if l=='C': n-=1
    elif f'/RES_{r}' in l: born[l]=n      # later commits come first, so a smaller number is older
me=f'{D}RES_{r}_gt5.md'; mine=born.get(me,10**6)
todo=re.search(r'Still to come: (.*)',g('show',f'{H}:{me}')); todo=todo[1].split(', ') if todo else []
give={}
for f,b in born.items():
    if f==me or b>=mine: continue
    o=set(re.findall(r'\btest_\w+|\bdata_tools\b|\bcaches\b',g('show',f'{H}:{f}')))
    for x in todo:
        if x in o or re.sub(r'_(part|on|with)_.*$','',x) in o and not x.endswith('_gt5'): give.setdefault(f.split('_')[-1][:-3].upper(),[]).append(x)
if '--dry' not in sys.argv:
    for who,xs in give.items(): subprocess.call(['python3','/home/user/gt/drop.py',r+'_gt5',f"{', '.join(xs)}: {who} claimed them first."]+xs)
print('given back:',give)
