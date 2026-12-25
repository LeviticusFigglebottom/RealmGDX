#!/bin/bash
# one line for each thing that is new: open request, inbox, queue
cd /home/user/RealmGDX; S=/home/user/gt10/state/seen; touch $S
while true; do
  if git fetch -q origin claude/cloud-hub 2>/dev/null; then
    T=$(git ls-tree -r origin/claude/cloud-hub docs/cloud/gate docs/cloud/INBOX_GT10.md | awk '{print $3,$4}')
    echo "$T" | grep -E 'REQ_|QUEUE.md|INBOX_GT10' | while read h f; do
      k="$h $f"; grep -qxF "$k" $S && continue
      echo "$k" >> $S; b=${f#docs/cloud/gate/REQ_}
      case $f in *REQ_*) echo "$T" | grep -q "gate/RES_$b$" || { R=$(git show origin/claude/cloud-hub:$f); B=$(echo "$R" | grep -m1 "^- branch:" | cut -c11-); case "$B" in *slopes-keep*|*motion-stand*|*ui-compass*) U="URGENT ";; *) U="";; esac; echo "${U}NEW ${f##*/} [$B] $(echo "$R" | grep -m1 "^- suites:" | cut -c10-150)"; };; *) echo "CHANGED $f";; esac
    done
  else echo "FETCH FAILED"; fi
  sleep 180
done
