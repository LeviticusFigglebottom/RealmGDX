#!/usr/bin/env python3
"""backlog.py [HHMM from] : suites other runners hold without a row, from the hub's working files (pull first); quick"""
import re,glob,sys,os
D='/home/user/hub/docs/cloud/gate/'; frm=sys.argv[1] if len(sys.argv)>1 else '0000'
T={os.path.basename(f):open(f,errors='replace').read() for f in glob.glob(D+'RE*_1229_*.md')+glob.glob(D+'RE*_1230_*.md')}
for f,s in sorted(T.items()):
    m=re.match(r'RES_(12\d\d_(\d{4})\S+)_(gt\d+)\.md',f)
    if not m or m[3]=='gt5' or m[2]<frm: continue
    q=T.get(f'REQ_{m[1]}.md',''); st=re.findall(r'\btest_\w+',(re.search(r'suites: (.*)',q) or ['',''])[1])
    al=''.join(v for k,v in T.items() if k.startswith('RES_'+m[1]))
    names=set(re.findall(r'test_\w+',' '.join(re.findall(r'(?i)(?:taken by|to come|waiting)[^\n]*',s))))
    op=[x for x in st if x in names and not re.search(r'\|\s*'+x+r'\b',al)]
    if op: print(m[3],m[1],(re.search(r'branch: (\S+)',q) or ['','?'])[1],':',' '.join(dict.fromkeys(op)))
