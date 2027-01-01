#!/usr/bin/env python3
"""tbefore.py : every red suite of T's player lists runs once more with REALM_TEST_AS_BEFORE=1 (asked for in the request); loop"""
import json,time
H='/home/user/gt6/'
while True:
    try: J=[json.loads(l) for l in open(H+'jobs.jsonl')]; have={j['id'] for j in J}; R={}
    except Exception: time.sleep(1); continue
    for l in open(H+'results.jsonl'): r=json.loads(l); R[r['id']]=r
    for j in J:
        r=R.get(j['id'])
        if r and '_t-player' in j['req'] and not (j['suite']=='test_n_family_e2e' and 'eb1142ca' in j['id']) and 'f5452c6c' not in j['id'] and not (j['suite']=='test_n_week_e2e') and not j.get('tag') and r['rc'] not in (0,-1,-2,-9,-15) and not j['suite'].startswith('test_gt6') and not j['suite'].endswith('gt6copy'):
            k=dict(j,tag='as_before',env={'REALM_TEST_AS_BEFORE':'1'},prio=-21); k['id']='|'.join([k['req'],k['commit'][:8],k['suite'],k.get('args',''),k['tag']])
            if k['id'] not in have: open(H+'jobs.jsonl','a').write(json.dumps(k)+'\n'); print('as before:',k['id'],flush=True)
    time.sleep(5)
