#!/usr/bin/env python3
"""wallnote.py <req> <older req> <sha> <older sha>: NOTE.md for test_wall_camera: the furthest leaps beside each other, then walltable.py"""
import re,subprocess,sys
n,o,s,t=sys.argv[1:]; W='/home/user/w/res/'
def r(q): return {m[1]:float(m[2]) for l in open(f'{W}{q}/test_wall_camera.log') if 'FAIL' in l for m in [re.search(r'WC4 :: (.*): the lens goes ([\d.]+) m',l)] if m}
def c(q): return re.search(r'(\d+) checks, (\d+) failed.*',open(f'{W}{q}/test_wall_camera.log').read())
a,b=r(o),r(n); x=c(n); out=f"**test_wall_camera on {s}: {x[0]}; {c(o)[2]} red on {t}.** The furthest leap (WC4, at most 0.35 m in a tick):\n\n| place | {t} | {s} |\n|---|---|---|\n"
for k in dict.fromkeys(list(a)+list(b)): out+=f"| {k} | {a.get(k,'green')} | {b.get(k,'green')} |\n"
out+=f"\nRed looks by hall, {t} -> {s}:\n\n"+subprocess.run(['python3','/home/user/w/walltable.py',n,o],capture_output=True,text=True).stdout
open(f'{W}{n}/NOTE.md','w').write(out); print(out[:out.index('Every red row')])
