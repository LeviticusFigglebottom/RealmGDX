#!/bin/bash
# one line for each result that is not green, each new request, inbox change, or a dead runner
cd /home/user/w; R=/home/user/RealmGDX; H=origin/claude/cloud-hub
n=$(cat seen_results 2>/dev/null || echo 0); d=0
[ -f seen_req ] || git -C $R ls-tree --name-only $H docs/cloud/gate/ | grep REQ_ | sort > seen_req
[ -f seen_inbox ] || git -C $R log -1 --format=%h $H -- docs/cloud/INBOX_GT4.md docs/cloud/gate/QUEUE.md > seen_inbox
while true; do
  python3 - <<'PY'
import json,os
W='/home/user/w/';p=W+'seen_keys'
R=[json.loads(l) for l in open(W+'results.jsonl') if l.strip()]
K={r['req']+'|'+r['label']+'|'+str(int(r['at'])) for r in R}
S=set(open(p).read().splitlines()) if os.path.exists(p) else K
for r in R:
    k=r['req']+'|'+r['label']+'|'+str(int(r['at']))
    if k not in S and r['verdict']!='PASS' and r['rc']!=-15: print('RED',r['req'],r['label'],r['verdict'],'|',r['lines'][0][:200] if r['lines'] else '',flush=True)
open(p,'w').write('\n'.join(sorted(K|S))+'\n')
PY
  for sk in $(tr ';' '\n' < state | grep -oE '[0-9]+_[^ ]+\|[^ ]+'); do l="logs/${sk/|/__}.log"; if [ -f "$l" ] && [ $(( $(date +%s) - $(stat -c %Y "$l") )) -gt 600 ] && grep -q '^SCRIPT ERROR' "$l" && ! grep -qxF "$sk" hung 2>/dev/null; then echo "HANGS? $sk: a script error, then ten minutes of silence"; echo "$sk" >> hung; fi; done
  pgrep -f bin/run_new.py >/dev/null && pgrep -f bin/auto.py >/dev/null || { [ $d = 0 ] && echo "RUNNER OR CLAIMER DEAD"; d=1; }
  [ -s tc_fail ] && { cat tc_fail; mv tc_fail tc_fail.seen; }
  if [ $((k++ % 6)) = 0 ] && git -C $R fetch -q origin 2>/dev/null; then
    git -C $R ls-tree --name-only $H docs/cloud/gate/ | grep REQ_ | sort > now_req; comm -13 seen_req now_req | grep -E 'REQ_' | sed 's/^/NEW /'; cp now_req seen_req
    i=$(git -C $R log -1 --format=%h $H -- docs/cloud/INBOX_GT4.md docs/cloud/gate/QUEUE.md); [ "$i" != "$(cat seen_inbox)" ] && { echo "INBOX/QUEUE changed $i"; echo $i > seen_inbox; }
  fi
  if [ "$(($(wc -l < jobs.jsonl)-$(cat results.jsonl drop.jsonl 2>/dev/null | wc -l)))" -le 3 ]; then [ -z "$low" ] && echo "FEW JOBS LEFT"; low=1; else low=; fi
  sleep 20
done
