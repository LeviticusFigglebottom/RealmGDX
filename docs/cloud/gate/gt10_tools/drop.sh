#!/bin/bash
# drop.sh 'job id' : takes a job that is not running off the list and renders
cd /home/user/gt10; python3 - "$1" <<'P'
import json,os,sys
H='/home/user/gt10/'; L=[l for l in open(H+'jobs.jsonl') if json.loads(l)['id']!=sys.argv[1]]
open(H+'jobs.tmp','w').writelines(L); os.replace(H+'jobs.tmp',H+'jobs.jsonl')
P
python3 runner.py "${1%%|*}" | tail -1
