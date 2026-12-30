#!/usr/bin/env python3
"""faults.py <req> : of test_settlement_placement each settlement with a fault and its lines, uncut, as text for a NOTE"""
import re,sys
print("\n**test_settlement_placement, each settlement with a fault and its lines, uncut:**\n\n```"); on=False
for l in open(f'/home/user/w/res/{sys.argv[1]}/test_settlement_placement.log').read().split('\n'):
    m=re.search(r', (\d+) faults$',l)
    if m: on=int(m[1])>0
    elif not l.startswith('         '): on=False
    if on or l.startswith(('FAIL','SUMMARY')): print(l)
print('```')
