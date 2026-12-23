#!/bin/bash
# take.sh REQ TREE COMMIT PRIO BASE "what" "basename" suites... : worktree, build, queue, description
set -e; q=$1 t=$2 c=$3 p=$4 b=$5 w="$6" bn="$7"; shift 7
cd /home/user/RealmGDX; [ -d /home/user/w/$t ] || git worktree add -q --detach /home/user/w/$t $c
cd /home/user/w/$t; bash tools/ci/run_godot_headless_ci.sh --list > /home/user/logs/core_$t.txt
cd /home/user/gt7; python3 mk.py $q $t $p $b "$@"
Q="$q" W="$w" B="$bn" python3 - <<'P'
import json,os
d=json.load(open('desc.json')); n={os.environ['Q']:dict(what=os.environ['W'],base=os.environ['B'])}; n.update({k:v for k,v in d.items() if k!=os.environ['Q']}); json.dump(n,open('desc.json','w'),indent=1)
P
[ -f ready/$t ] || pgrep -f "build.sh $t\$" >/dev/null || nohup setsid ./build.sh $t >/dev/null 2>&1 &
