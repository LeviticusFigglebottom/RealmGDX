#!/bin/bash
# one line for each red or not-run suite, runner trouble, and every new request/inbox/queue change
cd /home/user/gt6
./look.sh & L=$!; ./silent.sh & 
tail -n0 -F logs/runner.log 2>/dev/null | grep --line-buffered -E 'done .* rc -?[1-9]|done .*country_off|OOM|PUSH FAILED|Traceback|render |Error|HELD BY' & T=$!
trap 'kill $L $T; pkill -P $$' EXIT
while true; do
  sleep 60; for n in 3 4 5 7 8 9 10 11 12 13 14; do git -C /home/user/RealmGDX show origin/claude/cloud-hub:docs/cloud/STATUS_GT$n.md 2>/dev/null | grep -E "^- .*(2026-12-31|2027-).*(FOR GT6|for GT6|\*\*GT6)" | cut -c1-600 | while read -r x; do grep -qxF -- "$x" state/seen || { echo "$x" >> state/seen; echo "GT$n SAYS: $x"; }; done; done
  if ! pgrep -f 'runner.py$|begin.sh' >/dev/null; then echo "RUNNER IS NOT RUNNING"; sleep 600; fi
  n=$(python3 -c "
import json
r={json.loads(l)['id'] for l in open('results.jsonl')};print(sum(json.loads(l)['id'] not in r for l in open('jobs.jsonl')))")
  [ "$n" -lt 4 ] && { echo "QUEUE LOW: $n left"; sleep 600; }
done
