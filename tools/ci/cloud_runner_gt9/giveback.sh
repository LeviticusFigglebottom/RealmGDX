#!/bin/bash
# giveback.sh <req> <GTn>: nothing begun here, the other has it
cd /home/user/gt9; . ./env.sh; Q=$1_gt9; for p in $(pgrep -f XXX); do :; done
python3 - $Q <<'P'
import sys,json
q=sys.argv[1]; run=open('logs/runner.log').read(); L=[l for l in open('jobs.jsonl')]
b=[l for l in L if json.loads(l)['req']==q and 'start '+json.loads(l)['id'] in run]; print('begun already:',len(b))
open('jobs.jsonl','w').writelines(l for l in L if json.loads(l)['req']!=q or l in b)
P
rm -f notes/$Q.md; printf "# Result $Q (given back, by GT9)\n$2 has it; nothing was begun here.\n" > ../hub/docs/cloud/gate/RES_$Q.md; ./push.sh "GT9: $1 is $2's" docs/cloud/gate/RES_$Q.md
