#!/bin/bash
# Publishes only my own files, never by merge: take origin's newest tree, lay my files over it, commit, push. My files live in /home/user/gt7/out.
m="$1"; O=/home/user/gt7/out; cd /home/user/hub || exit 1
for i in $(seq 14); do
 git fetch -q origin claude/cloud-hub || { sleep 5; continue; }
 git reset -q --hard origin/claude/cloud-hub || exit 1
 [ -n "$(find $O/docs -name '*.md' -size 0)" ] && { echo "$(date -u) empty pages, no push"; exit 1; }
 cp -r $O/docs . ; git add docs/cloud/STATUS_GT7.md $(cd $O; ls docs/cloud/gate/RES_*.md 2>/dev/null)
 git diff --cached --quiet && exit 0
 git -c user.name=LeviticusFigglebottom -c user.email=LeviticusFigglebottom@users.noreply.github.com commit -q -m "$m" -m "
<the attribution lines of your own session>"
 git push -q origin HEAD:refs/heads/claude/cloud-hub 2>/dev/null && exit 0
 sleep $((RANDOM%4+1))
done; echo "$(date -u) push failed after 14 tries"; exit 1
