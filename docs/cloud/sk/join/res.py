#!/usr/bin/env python3
"""res.py FILE N MODE: settle the N-th (from 0) clash of FILE. MODE: ours | theirs | both (ours then theirs) | rboth | @FILE (text)"""
import sys,re
f,n,mode=sys.argv[1],int(sys.argv[2]),sys.argv[3]
s=open(f,encoding='utf8',newline='').read()
R=re.compile(r'<<<<<<< [^\n]*\n(.*?)(?:\|\|\|\|\|\|\| [^\n]*\n.*?)?=======\r?\n(.*?)>>>>>>> [^\n]*\n',re.S)
m=list(R.finditer(s))[n]; o,t=m.group(1),m.group(2)
new={'ours':o,'theirs':t,'both':o+t,'rboth':t+o}.get(mode) if mode[0]!='@' else open(mode[1:],encoding='utf8').read()
open(f,'w',encoding='utf8',newline='').write(s[:m.start()]+new+s[m.end():])
