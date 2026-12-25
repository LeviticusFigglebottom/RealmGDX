#!/usr/bin/env python3
"""open.py REQ...: for each suite of a request who has it and its verdict; prints what nobody names, and what is claimed without a row."""
import re,subprocess,sys
R='/home/user/RealmGDX';H='origin/claude/cloud-hub'
g=lambda *a:subprocess.run(['git','-C',R,*a],capture_output=True,text=True).stdout
g('fetch','-q','origin','claude/cloud-hub:refs/remotes/origin/claude/cloud-hub')
fs=g('ls-tree','--name-only',H,'docs/cloud/gate/').split()
for q in sys.argv[1:]:
    t=g('show',f'{H}:docs/cloud/gate/REQ_{q}.md'); s=re.findall(r'\b(?:test_\w+|data_tools|caches|overhaul)\b',' '.join(re.findall(r'suites:.*',t))); s=list(dict.fromkeys(s))
    txt={f.split('/')[-1][4:-3]:g('show',f'{H}:{f}') for f in fs if '/RES_'+q in f}
    done=set();cl={}
    for n,b in txt.items():
        for l in b.splitlines():
            for x in s:
                if re.search(r'\b'+x+r'\b',l):
                    if l.startswith('|'): done.add(x)
                    elif re.search('free|not mine|not run',l,re.I) and not re.search('taken|come',l,re.I): pass
                    else: cl.setdefault(x,set()).add(n.split('_')[-1])
    print(f"## {q} {re.search(r'branch: (.*)',t)[1]} | done {len(done)}/{len(s)}")
    print('  claimed:',', '.join(f'{x}({"/".join(sorted(cl[x]))})' for x in s if x not in done and x in cl))
    print('  NOBODY:',' '.join(x for x in s if x not in done and x not in cl))
