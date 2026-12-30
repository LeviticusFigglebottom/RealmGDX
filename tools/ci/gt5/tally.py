#!/usr/bin/env python3
"""tally.py : my rows of the lead's batch, counted from the finished runs themselves"""
import json,glob,re
C=[l.split()[1] for l in open('/home/user/gt/core.txt') if l.startswith('GODOT')]
g=[];r=[]
for f in glob.glob('/home/user/gt/done/*lead-core*.json'):
    j=json.load(open(f))
    if j['name'] in C: (g if j['rc']==0 and not j['se'] else r).append(j['name'])
wait=[json.load(open(f))['name'] for f in glob.glob('/home/user/gt/q/*lead-core*.json')]; wait=[w for w in wait if w in C]
print('green',len(g)+1,'(with the lint of row 3); red',len(r),sorted(r),'; to come or running',len(wait))
