#!/bin/bash
# take.sh REQ args... : fetch the branch, bring the hub up to date, add
cd /home/user/hub; git fetch -q origin claude/cloud-hub; (exec 9>/home/user/gt/hub.lock; flock 9; git merge -q --ff-only origin/claude/cloud-hub 2>&1 | tail -1)
[ -f docs/cloud/gate/RES_$1.md ] && { echo "RES exists already"; head -3 docs/cloud/gate/RES_$1.md; exit 1; }
b=$(grep -oP 'branch: \K\S+' docs/cloud/gate/REQ_$1.md | head -1); git -C /home/user/RealmGDX fetch -q origin $b
python3 /home/user/gt/add.py "$@" --new; echo "took $1 rc=$?"
# the jobs wait in hold/ until their worktree stands, so that only one process ever builds it
cd /home/user/gt; ls hold/*_$1__*.json >/dev/null 2>&1 || exit 1
c=$(grep -ho '"commit": "[0-9a-f]*' hold/*_$1__*.json | head -1 | cut -c12-19)
if [ -f /home/user/w/$c.ready ]; then mv hold/*_$1__*.json q/; else
setsid nohup bash -c "/home/user/gt/prep.sh $c; [ -f /home/user/w/$c.ready ] && mv /home/user/gt/hold/*_$1__*.json /home/user/gt/q/ || echo \"\$(date -u +%H:%M) PREP FAILED $c\" >> /home/user/gt/events.log" >> logs/prep_manual.out 2>&1 & fi
