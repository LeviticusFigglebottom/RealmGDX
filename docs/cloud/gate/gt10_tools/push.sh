#!/bin/bash
# push.sh "<msg>" file... : commit named files on the hub (and any other changed file of ours) and push, retrying races
exec 9>/home/user/gt10/push.lock; flock 9
cd /home/user/hub || exit 1
export GIT_AUTHOR_NAME=LeviticusFigglebottom GIT_AUTHOR_EMAIL=LeviticusFigglebottom@users.noreply.github.com
export GIT_COMMITTER_NAME=$GIT_AUTHOR_NAME GIT_COMMITTER_EMAIL=$GIT_AUTHOR_EMAIL
m="$1"; shift
[ $# -gt 0 ] && git add -- "$@"
for i in 1 2 3 4 5 6 7 8 9 10; do
  git add -u -- docs/cloud/gate docs/cloud/STATUS_GT10.md     # what another thread wrote meanwhile would stop the pull
  git diff --cached --quiet || git commit -qm "$m

Co-Authored-By: Claude Opus 5.6 <noreply@anthropic.com>
Claude-Session: (the line of your own session)"

  if git pull -q --rebase origin claude/cloud-hub 2>/home/user/gt10/state/pull.err; then
    git push -q origin HEAD:claude/cloud-hub 2>/home/user/gt10/state/push.err && { echo "pushed $(git rev-parse --short HEAD)"; exit 0; }
  else git rebase --abort 2>/dev/null; fi
  sleep $((RANDOM%3+1))
done
echo "PUSH FAILED"; cat /home/user/gt10/state/pull.err /home/user/gt10/state/push.err; exit 1
