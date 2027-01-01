#!/bin/bash
# push.sh "msg" file... : files already edited in the hub; commit and push with rebase, serialised
cd /home/user/hub; m="$1"; shift
exec 9>/home/user/gt/hub.lock; flock 9
for f in "$@"; do case $f in *RES_*_gt5.md) sed -i '1s/(final,/(FINAL,/' $f;; esac; done; git add -- "$@"; git diff --cached --quiet && exit 0
git -c user.name=LeviticusFigglebottom -c user.email=LeviticusFigglebottom@users.noreply.github.com commit -qm "$m

<the attribution lines of your own session>
"
for i in $(seq 30); do
 git fetch -q origin claude/cloud-hub || { sleep 2; continue; }
 git -c user.name=LeviticusFigglebottom -c user.email=LeviticusFigglebottom@users.noreply.github.com rebase -q --autostash origin/claude/cloud-hub || { git rebase --abort 2>/dev/null; [ -n "$(git diff --name-only --diff-filter=U)" ] && exit 2; sleep 2; git fetch -q; git -c user.name=LeviticusFigglebottom -c user.email=LeviticusFigglebottom@users.noreply.github.com rebase -q --autostash origin/claude/cloud-hub || { git rebase --abort; exit 2; }; }
 git push -q origin HEAD:refs/heads/claude/cloud-hub && exit 0; sleep $((RANDOM%2)).$((RANDOM%10)); done; exit 1
