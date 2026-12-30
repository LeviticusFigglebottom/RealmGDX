#!/bin/bash
# w.sh SECS: wake on red, new request, inbox/queue change, build failure, dead process, or when the queue runs dry
R=/home/user/gt7; H=/home/user/hub/docs/cloud; end=$(( $(date +%s)+${1:-1200} )); b0=$(cat $R/badn 2>/dev/null||echo 0)
bad(){ python3 -c "
import json
print(sum(1 for l in open('$R/results.jsonl') if (lambda o:o['rc']!=0 or o['se'])(json.loads(l))))"; }
t0=$(date +%s); while [ $(date +%s) -lt $end ]; do sleep 10
 [ "$(bad)" -gt $b0 ] && { why=RED; break; }
 if [ $(( ($(date +%s)-t0) % 30 )) -lt 10 ] && [ $(ls $R/jobs/*.json 2>/dev/null | wc -l) -le 3 ]; then
  git -C /home/user/hub fetch -q origin claude/cloud-hub 2>/dev/null
  [ -n "$(git -C /home/user/hub ls-tree --name-only origin/claude/cloud-hub docs/cloud/gate/ | sed 's|.*/||' | grep '^REQ_12[23]' | grep -vxFf $R/req_seen)" ] && { git -C /home/user/hub status --porcelain | grep -q . || git -C /home/user/hub merge -q --ff-only origin/claude/cloud-hub 2>/dev/null; why=REQ; break; }
 fi
 [ $(( $(date +%s)-t0 )) -gt $([ $(ls $R/jobs/*.json 2>/dev/null | wc -l) -gt 3 ] && echo 800 || echo 20) ] && [ -n "$(ls $H/gate | grep '^REQ_12[23]' | grep -vxFf $R/req_seen)" ] && { why=REQ; break; }
 cmp -s $R/inbox_seen $H/INBOX_GT7.md || { why=INBOX; break; }
 cmp -s $R/queue_seen $H/gate/QUEUE.md || { why=QUEUE; break; }
 [ -s /home/user/logs/build_fail ] && { why=BUILDFAIL; cat /home/user/logs/build_fail; break; }
 pgrep -f gt7/run.py >/dev/null || { why=DRIVER_DEAD; break; }
 pgrep -f 'bash ./loop.sh' >/dev/null || { why=LOOP_DEAD; break; }
 [ "$2" = dry ] || [ -n "$(ls $R/jobs/*.json $R/jobs/*.run 2>/dev/null)" ] || { why=DRY; break; }
done
bad > $R/badn; echo "WOKE ${why:-time}"; $R/t.sh | grep -v 1225_; tail -2 /home/user/logs/push.log; ls $R/ready | tr '\n' ' '; ls $H/gate | grep RES_1229 | tr '\n' ' '
