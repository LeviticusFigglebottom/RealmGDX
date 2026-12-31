#!/bin/bash
# plansout.sh <number> <dir> : the plans of a town survey as one archive on claude/cloud-gt3-plans (a branch without a parent, no game code)
cd /home/user/w; n=$1; d=$2; R=/home/user/RealmGDX; B=claude/cloud-gt3-plans
[ -d plansb ] || { git -C $R worktree add --detach -q /home/user/w/plansb && cd plansb && git checkout -q --orphan plans && git rm -rfq . ; cd /home/user/w; }
mkdir -p plansb/docs/cloud/gate/files; f=docs/cloud/gate/files/plans_$n.tar.gz
tar -C $d -czf plansb/$f $(ls $d); cd plansb; git add $f
git -c user.name=LeviticusFigglebottom -c user.email=LeviticusFigglebottom@users.noreply.github.com commit -qm "Plans of the towns for request $n

Co-Authored-By: Claude Opus 5.6 <noreply@anthropic.com>
Claude-Session: https://claude.ai/code/session_01UPFyE6Sf1MRHU7fkHyYwHT"
git push -q origin HEAD:refs/heads/$B; git log -1 --stat --format=%h; git ls-tree -r --name-only HEAD | wc -l
