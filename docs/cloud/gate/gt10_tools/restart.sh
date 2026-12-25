#!/bin/bash
# new runner code takes over; the earlier runner only drains what it began
cd /home/user/gt10
for p in $(pgrep -f "runner.py$"); do touch state/pause_$p; done
sleep 9
python3 - <<'P'
import json
H='/home/user/gt10/'; log=open(H+'logs/runner.log').read(); dn={json.loads(l)['id'] for l in open(H+'results.jsonl')}
run=[j['id'] for j in map(json.loads,open(H+'jobs.jsonl')) if j['id'] not in dn and log.rfind('start '+j['id']+'\n')>max(log.rfind('OOM during '+j['id']+' '),log.rfind('done '+j['id']+' '))]
open(H+'state/foreign','w').write('\n'.join(run)); print('drains:',run)
P
setsid nohup python3 /home/user/gt10/runner.py >> logs/runner.log 2>&1 < /dev/null &
sleep 2; pgrep -af "runner.py$"
