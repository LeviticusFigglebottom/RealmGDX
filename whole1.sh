#!/bin/bash
# whole.sh <req> <number for the plans> : first step of a "worldgen-whole" request on wg14: load check, both plans (published by planspub.sh), towns_whole old_empire
cd /home/user/w; R=$1; n=$2; K=${R}_gt3; q=$(git -C hub show origin/claude/cloud-hub:docs/cloud/gate/REQ_$R.md); C=$(sed -n 's/^- commit: *//p' <<<"$q"); B=$(sed -n 's/^- branch: *//p' <<<"$q")
git -C /home/user/RealmGDX fetch -q origin $B; ./hop.sh wg14 $C | cut -c1-200; [ "$(git -C wg14 rev-parse HEAD)" = "$C" ] || exit 1
mkdir -p stage/docs/cloud/gate res/$K; echo "# Result $K (taken by GT3, $(date -u +%H:%M) UTC: test_every_script_loads, the plan, test_towns_whole old_empire, dark_age, free_cities. The other two lists of test_towns_whole and the other suites are free, once the load check is green)" > stage/docs/cloud/gate/RES_$K.md
./say.sh "GT3: takes the first part of $R" "GT3 takes of $R (${C:0:8}): every_script_loads, the plan, towns_whole old_empire, dark_age, free_cities. The rest is free once the load check is green." docs/cloud/gate/RES_$K.md
rm -rf plans_0 plans_1; python3 - $K $B ${C:0:9} <<'P'
import json,sys
K,b,c=sys.argv[1:]; W='/home/user/w/'; d=json.load(open(W+'reqs.json')); d[K]=dict(branch=b,commit=c); json.dump(d,open(W+'reqs.json','w'),indent=1)
for i,t in enumerate(('old_empire:1:5',)):
    json.dump(dict(req=K,name='zz_plan_dump.'+t.replace(':','_'),wt=W+'wg14',cmd=f'mkdir -p {W}plans_{i} && export PD_OUT={W}plans_{i} PD_BIG=1; exec $G --headless --path game --script res://world/settlement/tools/zz_plan_dump.gd -- {t}',guard=1800,mem=3.5),open(W+f'q/019{i+1}_{K}__plan{i}.json','w'))
P
python3 add.py 0190 $K /home/user/w/wg14 test_every_script_loads; python3 add.py 0315 $K /home/user/w/wg14 'test_towns_whole:only=old_empire:1,old_empire:2,old_empire:3,old_empire:4'; python3 peaks.py
python3 add.py 0439 $K /home/user/w/wg14 'test_towns_whole:only=dark_age:1,dark_age:2,dark_age:3,dark_age:4'
python3 add.py 0439 $K /home/user/w/wg14 'test_towns_whole:only=free_cities:1,free_cities:2,free_cities:3,free_cities:4'
python3 peaks.py
