#!/bin/bash
# push.sh "msg" file... : files already edited in the hub; commit and push with rebase, serialised
cd /home/user/hub; m="$1"; shift
exec 9>/home/user/gt/hub.lock; flock 9
git add -- "$@"; git diff --cached --quiet && exit 0
git -c user.name=LeviticusFigglebottom -c user.email=LeviticusFigglebottom@users.noreply.github.com commit -qm "$m

PUT YOUR OWN SESSION ATTRIBUTION LINES HERE"
for i in 1 1 1 2 2 3 3 4 5 6 7 8; do
 git fetch -q origin claude/cloud-hub || { sleep 2; continue; }
 git -c user.name=LeviticusFigglebottom -c user.email=LeviticusFigglebottom@users.noreply.github.com rebase -q --autostash origin/claude/cloud-hub || { git rebase --abort 2>/dev/null; [ -n "$(git diff --name-only --diff-filter=U)" ] && exit 2; sleep 2; git fetch -q; git -c user.name=LeviticusFigglebottom -c user.email=LeviticusFigglebottom@users.noreply.github.com rebase -q --autostash origin/claude/cloud-hub || { git rebase --abort; exit 2; }; }
 git push -q origin HEAD:refs/heads/claude/cloud-hub && exit 0; sleep $((i*2)); done; exit 1
