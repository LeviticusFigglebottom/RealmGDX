#!/usr/bin/env python3
"""dueltable.py REQNAME "first line of the note": the lane's table out of the DUEL lines of a request's duel2 logs, into its note."""
import re,glob,sys,collections
W='/home/user/w/';n=sys.argv[1]
o=[sys.argv[2],'','| run | won | different fights | hero left | king left | dodged | parried | blocked | hit | guard broken | lost to plain | heavy | sweep | his people |','|'+'---|'*14]
for f in sorted(glob.glob(f'{W}logs/{n}__duel2*')):
    L=[l for l in open(f).read().splitlines() if l.startswith('DUEL')]
    if not L: continue
    g=lambda r,l:float(re.search(r,l)[1]); how=collections.Counter(); lost=collections.Counter()
    for l in L:
        for k,v in re.findall(r'"([^"]+)": ([\d.]+)',re.search(r"king's (\{.*?\})",l)[1]): how[k]+=int(float(v))
        for k,v in re.findall(r'"([^"]+)": ([\d.]+)',re.search(r'hurt by (\{.*?\})',l)[1]): lost[{'king:':'plain','king:heavy':'heavy','king:sweep':'sweep'}.get(k,k if k.startswith('king') else 'people')]+=float(v)
    m=lambda r:sum(g(r,l) for l in L)/len(L)
    o.append(f"| {f.split('duel2 ')[1][:-4]} | {sum(': WON' in l for l in L)} of {len(L)} | {len({re.sub('seed [0-9]+','',l) for l in L})} | {m(r'hero (-?[0-9]+)%'):.0f}% | {m(r'king (-?[0-9]+)%'):.0f}% | "+' | '.join(str(how[k]) for k in('dodged','parried','blocked','hit','guard_break'))+' | '+' | '.join(f'{lost[k]:.0f}' for k in('plain','heavy','sweep','people'))+' |')
    x={k:round(v) for k,v in lost.items() if k not in('plain','heavy','sweep','people')}
    if x: print(f,x)
o+=['','Hero left and king left are the means of the ten fights; blows and lost health are the sums of the ten.']
import os
if os.path.exists(f'{W}req/{n}.tail'): o.append(open(f'{W}req/{n}.tail').read())
open(f'{W}req/{n}.note','w').write('\n'.join(o)+'\n'); print('\n'.join(o))
