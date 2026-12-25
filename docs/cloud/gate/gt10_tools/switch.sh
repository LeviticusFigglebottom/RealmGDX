#!/bin/bash
# switch.sh TREE OLD8 NEWFULL : when no job of OLD8 is open or running, puts TREE on NEWFULL and imports
cd /home/user/gt10; T=$1; O=$2; N=$3
while python3 - "$O" <<'P'
import json,sys
d={json.loads(l)['id'] for l in open('results.jsonl')}
sys.exit(0 if any(j['commit'][:8]==sys.argv[1] and j['id'] not in d for j in map(json.loads,open('jobs.jsonl'))) else 1)
P
do sleep 5; done
sleep 3; rm -f state/ready_$O; [ -L /home/user/w/$O ] && rm /home/user/w/$O
git -C /home/user/w/$T checkout -q -f --detach $N && ln -sfn /home/user/w/$T /home/user/w/${N:0:8} && python3 prefetch.py $N
