#!/bin/bash
. /home/user/gt6/env.sh
exec 9>/home/user/gt6/push.lock; flock 9; cd /home/user/hub
git add -u -- docs/cloud/STATUS_GT6.md docs/cloud/gate 2>/dev/null; git diff --cached --quiet || git commit -qm "GT6: results
${GT_ATTRIBUTION:+
$GT_ATTRIBUTION}"
git pull -q --rebase origin claude/cloud-hub || { git rebase --abort; echo PULL FAILED; }
