#!/bin/bash
. /home/user/gt6/env.sh
# push.sh "<msg>" file... : commit named files on the hub (and any other changed file of ours) and push, retrying races
exec 9>/home/user/gt6/push.lock; flock 9
cd /home/user/hub || exit 1
export GIT_AUTHOR_NAME=LeviticusFigglebottom GIT_AUTHOR_EMAIL=LeviticusFigglebottom@users.noreply.github.com
export GIT_COMMITTER_NAME=$GIT_AUTHOR_NAME GIT_COMMITTER_EMAIL=$GIT_AUTHOR_EMAIL
m="$1"; shift
[ $# -gt 0 ] && git add -- "$@"
for i in $(seq 30); do
  git add -u -- docs/cloud/gate docs/cloud/STATUS_GT6.md     # what another thread wrote meanwhile would stop the pull
  git diff --cached --quiet || git commit -qm "$m

${GT_ATTRIBUTION:-}"

  if git pull -q --rebase origin claude/cloud-hub 2>/tmp/gt6pull.err; then
    git push -q origin HEAD:claude/cloud-hub 2>/tmp/gt6push.err && { echo "pushed $(git rev-parse --short HEAD)"; exit 0; }
  elif grep -q "could not apply" /tmp/gt6pull.err; then      # somebody else holds one of the files: theirs stays, the rest goes on
    git rebase --abort 2>/dev/null; T=$(mktemp -d); B=$(git merge-base HEAD origin/claude/cloud-hub)
    git diff --name-only --diff-filter=AM $B HEAD | while read f; do
      if git cat-file -e origin/claude/cloud-hub:$f 2>/dev/null && ! git show origin/claude/cloud-hub:$f | grep -q GT6; then echo "HELD BY ANOTHER: $f"; continue; fi
      mkdir -p $T/$(dirname $f); cp $f $T/$f; done
    git reset -q --hard origin/claude/cloud-hub; cp -r $T/. . ; git add docs/cloud/STATUS_GT6.md docs/cloud/gate/RES_*.md; rm -r $T
  else git rebase --abort 2>/dev/null; fi
  sleep $((RANDOM%3+1))
done
echo "PUSH FAILED"; cat /tmp/gt6pull.err /tmp/gt6push.err; exit 1
