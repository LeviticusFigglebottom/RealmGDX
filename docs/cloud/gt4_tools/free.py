#!/usr/bin/env python3
"""free.py REQ: suites of a request, wherever they stand in it, that no RES page of it names."""
import re,subprocess,sys
R='/home/user/RealmGDX';H='origin/claude/cloud-hub';g=lambda *a:subprocess.run(['git','-C',R,*a],capture_output=True,text=True).stdout
g('fetch','-q','origin','+claude/cloud-hub:refs/remotes/'+H); q=sys.argv[1]
s=list(dict.fromkeys(re.findall(r'\btest_\w+',g('show',f'{H}:docs/cloud/gate/REQ_{q}.md')))); o=''
for f in g('ls-tree','--name-only',H,'docs/cloud/gate/').split():
    if '/RES_'+q in f: o+=g('show',f'{H}:{f}')
n=set(re.findall(r'\btest_\w+','\n'.join(re.split(r'(?:FREE|Free|are free|free:)',l)[0] for l in o.splitlines())))
print(' '.join(x for x in s if x not in n))
