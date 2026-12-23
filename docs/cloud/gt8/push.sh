#!/bin/bash
# push.sh "msg" files... : commit named files in hub, rebase, push with retries
cd /home/user/w/hub || exit 1
exec 9>/home/user/gt8/push.lock; flock 9
m="$1"; shift
if [ $# -gt 0 ]; then git add -- "$@"
git diff --cached --quiet || git -c user.name=LeviticusFigglebottom -c user.email=LeviticusFigglebottom@users.noreply.github.com commit -qm "$m

Co-Authored-By: Claude Opus 5.6 <noreply@anthropic.com>
Claude-Session: https://claude.ai/code/session_01F3vrUNfnjDCiTW3veJZYRr"; fi
for i in 1 2 3 4 5 6; do
 git -c user.name=LeviticusFigglebottom -c user.email=LeviticusFigglebottom@users.noreply.github.com pull -q --rebase --autostash origin claude/cloud-hub || { echo REBASE_FAIL; git status | head; git rebase --abort; git reset -q --hard origin/claude/cloud-hub; exit 2; }
 git push -q origin HEAD:claude/cloud-hub 2>/tmp/perr && { echo pushed; exit 0; }
 sleep $((i*2))
done; cat /tmp/perr; exit 1
