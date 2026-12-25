#!/usr/bin/env python3
"""suites of today's requests that no RES of the same request names"""
import subprocess,re,sys
g=lambda *a: subprocess.run(['git','-C','/home/user/RealmGDX',*a],capture_output=True,text=True).stdout
g('fetch','-q','origin','claude/cloud-hub'); X='origin/claude/cloud-hub'
fs=g('ls-tree','--name-only',X,'docs/cloud/gate/').split()
for f in fs:
    m=re.search(r'REQ_(122[4-9]_(\d+)_.*)\.md$',f)
    if not m or (m[1].startswith('1224') and m[2]<(sys.argv[1] if len(sys.argv)>1 else '180000')): continue
    q=g('show',X+':'+f); rs=[h for h in fs if '/RES_'+m[1] in h]; t=' '.join(g('show',X+':'+h) for h in rs)
    if re.search('supersed|withdrawn',q+t,re.I): note='(superseded/withdrawn words)'
    else: note=''
    s=re.findall(r'\b(test_\w+|data_tools|op_lint|lambda_lint|caches)\b',' '.join(l for l in q.splitlines() if 'suites' in l or 'part ' in l))
    t2=re.sub(r'(Free|free)[^.\n]*:[^\n]*','',t)
    o=[x for x in dict.fromkeys(s) if not re.search(r'\b'+x+r'\b',t2)]
    if re.search(r"(?i)taken by GT\d+( whole)?,[^\n]{0,40}UTC(, (all|both|whole|next)|\.|$)", t, re.M) and not re.search(r"taken by GT\d+[^\n]*: *(suites )?test_", t): note+=" [taken whole?]"
    if o: print(m[1],note,re.search(r'branch: (\S+)',q)[1] if re.search(r'branch: (\S+)',q) else '',len(o),'of',len(s),'|',' '.join(o)[:400])
