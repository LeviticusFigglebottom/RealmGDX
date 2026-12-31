#!/bin/bash
# plans.sh NUMBER file... : packs plan json files and pushes them on claude/cloud-gt6-plans
. /home/user/gt6/env.sh; W=/home/user/plans_wt; cd /home/user/RealmGDX
export GIT_AUTHOR_NAME=LeviticusFigglebottom GIT_AUTHOR_EMAIL=LeviticusFigglebottom@users.noreply.github.com GIT_COMMITTER_NAME=LeviticusFigglebottom GIT_COMMITTER_EMAIL=LeviticusFigglebottom@users.noreply.github.com
[ -d $W ] || { git worktree add -q --detach $W origin/claude/cloud-gt3-plans 2>/dev/null || { git fetch -q origin claude/cloud-gt3-plans && git worktree add -q --detach $W FETCH_HEAD; }; }
n=$1; shift; cd /tmp/plans && tar czf $W/docs/cloud/gate/files/plans_$n.tar.gz "$@" && cd $W && git add docs/cloud/gate/files/plans_$n.tar.gz && git commit -qm "Plans of the towns for request $n

$GT_ATTRIBUTION" && git push -q origin HEAD:refs/heads/claude/cloud-gt6-plans && git log -1 --format='pushed %h' && ls -la docs/cloud/gate/files/plans_$n.tar.gz
