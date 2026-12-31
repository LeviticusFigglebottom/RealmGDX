#!/bin/bash
# newtree.sh TREE COMMIT: worktree, import seeded from the newest built tree, core list, sha, build queue
set -e; t=$1; c=$2; cd /home/user/RealmGDX; [ -d /home/user/w/$t ] || git worktree add -q --detach /home/user/w/$t $c
cd /home/user/w/$t; bash tools/ci/run_godot_headless_ci.sh --list > /home/user/logs/core_$t.txt
s=$(ls -t /home/user/gt7/ready | head -1); [ -d game/.godot ] || { cp -a ../$s/game/.godot game/; (cd ../$s && git ls-files -o --exclude-standard game | grep -E '\.(import|uid)$' | grep -v zz_ | tar cf - -T - | tar xf - -C ../$t --skip-old-files); }
T=$t C=$(git rev-parse --short=9 HEAD) python3 -c "
import json,os; p='/home/user/gt7/shas.json'; d=json.load(open(p)); d[os.environ['T']]=os.environ['C']; json.dump(d,open(p,'w'))"; echo $t >> /home/user/gt7/tobuild
