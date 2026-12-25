#!/usr/bin/env python3
"""cloak.py RES: a table of test_cloak_valley's lines into req/RES.note"""
import re,sys
W='/home/user/w/';q=sys.argv[1];t=open(W+f'logs/{q}__test_cloak_valley.log').read()
R=re.findall(r'^(\S[^\n]*?) +([\d.]+) m/s at most, eye [\d.]+: hem (\d+) mm in a frame at most, (\d+) of (\d+) over 45; through it ([\d.]+) cm, in (\d+) of (\d+) looks',t,re.M)
o='''**test_cloak_valley measures; "[FAIL] EXACT" is how it prints a line, and it always ends with quit(1): not a verdict.** In the living valley, near by, each way twice:

| way | m/s at most | hem in one frame, mm | frames over 45 mm | boot past the cloth's outer face, cm | looks |
|---|---|---|---|---|---|
'''
for r in R:
    if r[0]!='stands': o+=f'| {r[0]} | {r[1]} | {r[2]} | {r[3]} of {r[4]} | {r[5]} | {r[6]} of {r[7]} |\n'
s=[r for r in R if r[0]=='stands']
o+=f"\nStanding between them ({len(s)} times): through by {max(float(r[5]) for r in s)} cm at most, the hem {max(int(r[2]) for r in s)} mm in a frame at most.\n"
open(W+f'req/{q}.note','w').write(o); print(o)
