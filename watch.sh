#!/bin/bash
# prints: new open requests, inbox/queue changes, verdicts that are not PASS, finals, dead helpers
cd /home/user/RealmGDX; H=origin/claude/cloud-hub; S=/home/user/w/watch.seen; touch $S
ih=$(git rev-parse $H:docs/cloud/INBOX_GT3.md); qh=$(git rev-parse $H:docs/cloud/gate/QUEUE.md); n=$(cat /home/user/w/watch.n 2>/dev/null || echo 0); pp=$(grep -c PUSH-FAILED /home/user/w/push.log 2>/dev/null)
while true; do
  git fetch -q origin claude/cloud-hub 2>/dev/null
  a=$(git rev-parse $H:docs/cloud/INBOX_GT3.md); [ "$a" != "$ih" ] && echo "INBOX_GT3 changed" && ih=$a
  a=$(git rev-parse $H:docs/cloud/gate/QUEUE.md); [ "$a" != "$qh" ] && echo "QUEUE.md changed" && qh=$a
  git ls-tree --name-only $H docs/cloud/gate/ | sed 's#.*/##' > /tmp/gate.l
  for r in $(grep ^REQ_ /tmp/gate.l); do x=${r#REQ_}; grep -qx "RES_$x" /tmp/gate.l || { grep -qx "$x" $S || { echo $x >> $S; { [[ $x =~ _(motion|creatures|worldgen|country|bodies|weapons|nature|look|perf|slopes) ]] || git show $H:docs/cloud/gate/REQ_$x 2>/dev/null | grep -qE 'pc-playtest3|prod-motion-shoulders|prod-weapons-aim|prod-ui-player-words|pc-country'; } && echo "OPEN $x"; }; }; done
  if [ -f /home/user/w/runner.log ]; then
tail -n +$((n+1)) /home/user/w/runner.log | grep -vE "'verdict': 'PASS'" | cut -c1-260; n=$(wc -l < /home/user/w/runner.log); echo $n > /home/user/w/watch.n
    pgrep -f w/runner.py >/dev/null || pgrep -f 'python3 runner.py' >/dev/null || echo "RUNNER DEAD"
  fi
  pf=$(grep -c PUSH-FAILED /home/user/w/push.log 2>/dev/null); [ "${pf:-0}" -gt "${pp:-0}" ] && echo "PUSH-FAILED ($pf)"; pp=$pf
  python3 - <<'P'
import json,os
W='/home/user/w'
try: seen=set(open(W+'/watch.se').read().split('\n'))
except OSError: seen=set()
for x in json.load(open(W+'/running.json')):
    k=x['req']+'/'+x['name']; f=f"{W}/res/{k}.log"
    if k not in seen and os.path.exists(f) and '\nSCRIPT ERROR:' in open(f,errors='replace').read():
        print('SCRIPT ERROR in a run that goes on:',k,flush=True); open(W+'/watch.se','a').write(k+'\n')
P
  sleep 45
done
