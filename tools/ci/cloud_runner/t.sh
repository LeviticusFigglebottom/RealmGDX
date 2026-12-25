#!/bin/bash
# short look: what woke me, results since last look, unseen reds, inbox news, unseen requests in full
cd /home/user/gt7; date -u +%H:%M; ls jobs/*.run | sed 's#.*/##' | cut -c1-90; tr ';' '\n' < status.txt; echo; n=$(cat seen_n 2>/dev/null || echo 0); m=$(wc -l < results.jsonl)
tail -n +$((n+1)) results.jsonl | python3 -c "
import sys,json
for l in sys.stdin:
  o=json.loads(l)
  if o['req']=='seed': continue
  bad=o['rc']!=0 or o['se']; print(o['end'],o['tree'],o['suite'],o['rc'],o['secs'],'s',o['peak'],'MB', 'SE%d'%o['se'] if o['se'] else '','BASE' if o['id'].endswith('_base') else '')
  if bad: print('\n'.join('      '+x[:420] for x in (o['fails'] or o['tail'])[:7]))"
echo $m > seen_n; diff inbox_seen ../hub/docs/cloud/INBOX_GT7.md | grep '^>'; cp ../hub/docs/cloud/INBOX_GT7.md inbox_seen
for r in $(ls ../hub/docs/cloud/gate | grep '^REQ_122[4-9]' | grep -vxFf req_seen); do echo NEW $r; sed -n 2,8p ../hub/docs/cloud/gate/$r | cut -c1-420; echo $r >> req_seen; done; ./parts.sh | grep -v 'unnamed: - ' | tail -4
diff /home/user/gt7/queue_seen /home/user/hub/docs/cloud/gate/QUEUE.md | grep '^>'; cp /home/user/hub/docs/cloud/gate/QUEUE.md /home/user/gt7/queue_seen
