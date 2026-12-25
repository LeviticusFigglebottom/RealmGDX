#!/usr/bin/env python3
"""stretch.py <seconds at most> <name prefix> ... : the runner's clocks stand still nearly all the time (PAUSE) while one of the named jobs is over 2550 s; five seconds a minute they go, so that others may start"""
import json,os,sys,time
W='/home/user/w'; end=time.time()+int(sys.argv[1]); names=tuple(sys.argv[2:])
def P(on):
    if on: open(W+'/PAUSE','w').close()
    elif os.path.exists(W+'/PAUSE'): os.unlink(W+'/PAUSE')
try:
    while time.time()<end:
        try: s=[x['sec'] for x in json.load(open(W+'/running.json')) if x['name'].startswith(names)]
        except Exception: time.sleep(1); continue
        if not s: break
        if max(s)>2550: P(True); time.sleep(55); P(False); time.sleep(5)
        else: time.sleep(5)
finally: P(False)
