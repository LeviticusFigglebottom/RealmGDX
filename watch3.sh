#!/bin/bash
# watch3.sh : new free suites (leftall.py), inbox changes, verdicts that are not PASS, script errors in runs that go on, empty queue, dead helpers
cd /home/user/w; H=origin/claude/cloud-hub; touch watch3.seen
ih=$(git -C hub rev-parse $H:docs/cloud/INBOX_GT3.md); qh=$(git -C hub rev-parse $H:docs/cloud/gate/QUEUE.md); n=$(cat watch.n 2>/dev/null || echo 0)
while true; do
  python3 leftall.py 1230_104 2>/dev/null | cut -c1-600 | while read -r l; do k=$(awk '{print $1,$4}' <<<"$l"); grep -qxF "$k" watch3.seen || { echo "$k" >> watch3.seen; echo "FREE $l"; }; done
  a=$(git -C hub rev-parse $H:docs/cloud/INBOX_GT3.md); [ "$a" != "$ih" ] && echo "INBOX_GT3 changed" && ih=$a
  a=$(git -C hub rev-parse $H:docs/cloud/gate/QUEUE.md); [ "$a" != "$qh" ] && echo "QUEUE.md changed" && qh=$a
  if [ -f runner.log ]; then tail -n +$((n+1)) runner.log | grep -vE "'verdict': 'PASS'.*'se': 0," | cut -c1-260; n=$(wc -l < runner.log); echo $n > watch.n; pgrep -f 'python3 runner.py' >/dev/null || echo "RUNNER DEAD"; fi
  for f in $(python3 -c "
import json
for x in json.load(open('running.json')): print('res/%s/%s.log'%(x['req'],x['name']))" 2>/dev/null); do grep -qxF "$f" watch3.seen || { grep -q '^SCRIPT ERROR:' $f && { echo $f >> watch3.seen; echo "SCRIPT ERROR in a run that goes on: $f"; }; }; done
  if [ -f runner.log ] && [ -z "$(ls q/*.json 2>/dev/null)" ] && [ "$(cat running.json)" = "[]" ]; then [ -e watch.idle ] || { echo "QUEUE EMPTY, NOTHING RUNS"; touch watch.idle; }; else rm -f watch.idle; fi
  for t in tc_*.log; do [ -f "$t" ] && ! grep -qxF $t.$(stat -c %Y $t) watch3.seen && { echo $t.$(stat -c %Y $t) >> watch3.seen; echo "TREE ${t}: $(grep -c 'native smoke OK' $t) ok"; }; done
  sleep 25
done
