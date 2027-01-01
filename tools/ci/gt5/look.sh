#!/bin/bash
# waits for something that needs a person's eye: a new open request, an inbox change, a red, an error, an empty queue
B=/home/user/gt; cd /home/user/hub; end=$(( $(date +%s) + ${1:-6000} )); touch $B/events.log $B/seen
n0=$(cat $B/evpos 2>/dev/null || echo 0)
while :; do
 git fetch -q origin claude/cloud-hub 2>/dev/null; out=""
 while read -r l; do [ -n "$l" ] || continue; n=$(echo "$l" | cut -d' ' -f2); [[ "$l" == *"(RES exists)"* ]] && continue; grep -qxF $n $B/seen && continue; [ $(ls $B/q | grep json | grep -vc "^7_") -le 8 ] || continue; echo $n >> $B/seen; out+="OPEN $n (nobody on it): $l"$'\n'; done < <(python3 $B/free.py $([ $(ls $B/q | grep json | grep -vc "^7_") -le 3 ] && ! grep -q "alone.*true" $B/q/*.json 2>/dev/null && echo 5 || echo 0))
 i=$(git rev-parse origin/claude/cloud-hub:docs/cloud/INBOX_GT5.md origin/claude/cloud-hub:docs/cloud/gate/QUEUE.md | tr '\n' ' '); [ "$i" != "$(cat $B/inbox 2>/dev/null)" ] && { [ -f $B/inbox ] && out+="INBOX or QUEUE changed"$'\n'; echo "$i" > $B/inbox; }
 x=$(tail -n +$((n0+1)) $B/events.log | grep -vE ' GREEN .* se=0$| GREEN runner'); [ -n "$x" ] && out+="$x"$'\n'
{ pgrep -f "python3 runner.py" >/dev/null || pgrep -f go.sh >/dev/null; } || out+="RUNNER DEAD"$'\n'
 [ $(( $(ls $B/q $B/hold | grep -c json) - $(pgrep -fc -- 'headless --path game --script') )) -le 1 ] && [ -z "$(find $B/lowsaid -mmin -60 2>/dev/null)" ] && { touch $B/lowsaid; true; } && out+="QUEUE LOW"$'\n'
 [ -n "$out" ] || [ $(date +%s) -gt $end ] && { wc -l < $B/events.log > $B/evpos; date -u; echo "$out"; tail -n +$((n0+1)) $B/events.log; ls $B/q | wc -l; exit 0; }
 sleep 100; done
