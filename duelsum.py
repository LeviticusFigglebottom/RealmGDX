#!/usr/bin/env python3
"""duelsum.py <res dir>: per run of duel2 what was won, how many fights differ, and the means"""
import glob,re,sys,statistics as s
print('| run | won | different fights | seconds | king left | hero left |\n|---|---|---|---|---|---|')
for f in sorted(glob.glob(f'/home/user/w/res/{sys.argv[1]}/*.log')):
    L=[re.sub(r'^DUEL .*?seed \d+: ','',l) for l in open(f) if l.startswith('DUEL')]
    v=[(m[1]=='WON',int(m[2]),int(m[3]),int(m[4])) for l in L if (m:=re.match(r'(WON|dead) (\d+) s king (\d+)% hero (\d+)%',l))]
    if v: print(f"| {f.split('/')[-1][:-4]} | {sum(x[0] for x in v)} of {len(v)} | {len(set(L))} | {s.mean(x[1] for x in v):.0f} ({min(x[1] for x in v)} to {max(x[1] for x in v)}) | {s.mean(x[2] for x in v):.0f} % | {s.mean(x[3] for x in v):.0f} % |")
