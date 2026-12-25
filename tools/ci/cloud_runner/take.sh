#!/bin/bash
# take.sh REQ TREE COMMIT PRIO BASE "what" "basename" suites... : worktree, build, queue, description
sed -i "/^$2\$/d" /home/user/gt7/dropped_trees 2>/dev/null || true
set -e; q=$1 t=$2 c=$3 p=$4 b=$5 w="$6" bn="$7"; shift 7
cd /home/user/RealmGDX; [ -d /home/user/w/$t ] || git worktree add -q --detach /home/user/w/$t $c
cd /home/user/w/$t; bash tools/ci/run_godot_headless_ci.sh --list > /home/user/logs/core_$t.txt
cd /home/user/gt7; python3 mk.py $q $t $p $b "$@"
Q="$q" W="$w" B="$bn" python3 - <<'P'
import json,os
d=json.load(open('desc.json')); n={os.environ['Q']:dict(what=os.environ['W'],base=os.environ['B'])}; n.update({k:v for k,v in d.items() if k!=os.environ['Q']}); json.dump(n,open('desc.json','w'),indent=1)
P
echo "$t" >> /home/user/gt7/tobuild
T="$t" C="$(git -C /home/user/w/$t rev-parse --short=9 HEAD)" python3 -c "
import json,os; p='/home/user/gt7/shas.json'; d=json.load(open(p)); d[os.environ['T']]=os.environ['C']; json.dump(d,open(p,'w'))"
