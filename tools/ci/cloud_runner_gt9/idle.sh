#!/bin/bash
cd /home/user/gt9; t=$(( $(date +%s)+${1:-570} ))
while [ $(date +%s) -lt $t ]; do
  o=$(python3 open.py 245959 | awk '$1>="1225_044"' | grep -vE 'taken whole|withdrawn words'); [ -n "$o" ] && { echo "$o" | cut -c1-400; break; }
  h=$(git -C ../RealmGDX rev-parse origin/claude/cloud-hub:docs/cloud/INBOX_GT9.md origin/claude/cloud-hub:docs/cloud/gate/QUEUE.md | tr '\n' ' '); p=$(cat state/h_INBOX_GT9.md state/h_QUEUE.md | tr '\n' ' '); [ "$h" = "$p" ] || { echo "INBOX or QUEUE changed"; break; }
  sleep 60
done; date -u; pgrep -f 'runner.py$' >/dev/null || echo RUNNER DEAD; pgrep -f look.sh >/dev/null || echo LOOK DEAD
