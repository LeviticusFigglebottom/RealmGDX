#!/bin/bash
# waits for something that needs a person's eye: a new open request, an inbox change, a red, an error, an empty queue
B=/home/user/gt; cd /home/user/hub; end=$(( $(date +%s) + ${1:-6000} )); touch $B/events.log $B/seen
n0=$(cat $B/evpos 2>/dev/null || echo 0)
while :; do
 git fetch -q origin claude/cloud-hub 2>/dev/null; out=""
 for f in $(git ls-tree --name-only origin/claude/cloud-hub docs/cloud/gate/ | grep /REQ_); do n=$(basename $f .md); n=${n#REQ_}
  grep -qxF $n $B/seen && continue
  git cat-file -e origin/claude/cloud-hub:docs/cloud/gate/RES_$n.md 2>/dev/null && { echo $n >> $B/seen; continue; }
  t=${n#*_}; age=$(( $(date +%s) - $(date -u -d "2026-${n:0:2}-${n:2:2} ${t:0:2}:${t:2:2}" +%s) )); [[ $n =~ _weapons ]] && [ $age -lt 300 ] && continue
  if git show origin/claude/cloud-hub:docs/cloud/gate/REQ_$n.md | grep -qE 'claude/(pc-playtest3|prod-motion-shoulders|prod-weapons-aim|prod-ui-player-words)'; then out+="FIRST OF ALL: "; elif ! [[ $n =~ _(nature|look|perf) ]]; then t=${n#*_}; h=$(( $(date +%s) - $(date -u -d "2026-${n:0:2}-${n:2:2} ${t:0:2}:${t:2:2}" +%s) )); [ $h -lt 1500 ] && continue; fi
  echo $n >> $B/seen; out+="OPEN $n"$'\n'; done
 i=$(git rev-parse origin/claude/cloud-hub:docs/cloud/INBOX_GT5.md origin/claude/cloud-hub:docs/cloud/gate/QUEUE.md | tr '\n' ' '); [ "$i" != "$(cat $B/inbox 2>/dev/null)" ] && { [ -f $B/inbox ] && out+="INBOX or QUEUE changed"$'\n'; echo "$i" > $B/inbox; }
 x=$(tail -n +$((n0+1)) $B/events.log | grep -v ' GREEN '); [ -n "$x" ] && out+="$x"$'\n'
{ pgrep -f "python3 runner.py" >/dev/null || pgrep -f go.sh >/dev/null; } || out+="RUNNER DEAD"$'\n'
 [ -z "$(ls $B/q $B/hold | grep json)" ] && [ ! -f $B/idle_ok ] && out+="QUEUE EMPTY"$'\n'
 [ -n "$out" ] || [ $(date +%s) -gt $end ] && { wc -l < $B/events.log > $B/evpos; date -u; echo "$out"; tail -n +$((n0+1)) $B/events.log; ls $B/q | wc -l; exit 0; }
 sleep 180; done
