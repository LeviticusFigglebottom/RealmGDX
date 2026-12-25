#!/bin/bash
# returns when: a new red, a new open request, build failure, driver/loop death, or $1 seconds
R=/home/user/gt7; end=$(( $(date +%s) + ${1:-540} ))
reds(){ python3 - <<'P'
import json,os
f='/home/user/gt7/results.jsonl'
print(sum(1 for l in (open(f) if os.path.exists(f) else []) if (lambda o:(o['rc']!=0 or o['se']) and not o['id'].endswith('_base'))(json.loads(l))))
P
}
touch $R/seen_open $R/seen_red; o0=$(grep MINE $R/seen_open); r0=$(cat $R/seen_red); [ -z "$r0" ] && r0=0
ib0=$(md5sum < /home/user/hub/docs/cloud/INBOX_GT7.md)
while [ $(date +%s) -lt $end ]; do
 r=$(reds); [ $((r-r0)) -ge 8 ] && { echo "NEW RED ($r0 -> $r)"; break; }
 nw=$(ls /home/user/hub/docs/cloud/gate | grep '^REQ_122[4-9]' | sed 's/^REQ_//;s/.md$//' | grep -E 'playtest|weapons|motion|country|worldgen|nature|look|perf|slopes|bodies|z-next|_one' | grep -vxF -f <(cat $R/seen_rank; sed "s/^REQ_//;s/.md$//" $R/req_seen; echo zzz)); pend=$(ls $R/jobs/0[0-3]_*.json 2>/dev/null | wc -l); [ $pend -ge 0 ] && nw=$(echo "$nw" | grep -E 'playtest|worldgen-twenty|worldgen-sixty')

 [ -n "$nw" ] && { echo "NEW REQUEST: $nw"; echo "$nw" >> $R/seen_rank; break; }
 [ -s /home/user/logs/build_fail ] && { echo BUILDFAIL; cat /home/user/logs/build_fail; break; }
[ -s /home/user/hub/docs/cloud/INBOX_GT7.md ] && [ "$(md5sum < /home/user/hub/docs/cloud/INBOX_GT7.md)" != "$ib0" ] && { echo INBOX CHANGED; break; }
 pgrep -f gt7/run.py >/dev/null || { echo DRIVER DEAD; break; }; pgrep -f loop.sh >/dev/null || { echo LOOP DEAD; break; }
 for f in $R/jobs/[0-9][0-9]_[0-9][0-9][0-9][0-9]_*_base.json; do [ -e "$f" ] && b=$(basename $f) && mv $f $R/jobs/${b:0:2}_000b_${b:3}; done
 for f in $R/jobs/[0-9][0-9]_000b_*_alone.json; do [ -e "$f" ] && sed -i "s/\"alone\": true/\"alone\": false/" $f && b=$(basename $f) && mv $f $R/jobs/${b:0:2}_950_${b:8}; done   # the alone ones together at the end of their rank: the box is emptied once
 if [ $(ls $R/jobs/0*.json 2>/dev/null | wc -l) -lt 2 ]; then fp=$(python3 $R/freeparts.py); [ -n "$fp" ] && { echo "FREE $fp"; echo "$fp" | awk "{print \$1}" >> $R/free_seen; break; }; fi
 nm=$(cd /home/user/hub/docs/cloud/gate; grep -l GT7 REQ_* | grep -vxFf $R/named_seen); [ -n "$nm" ] && { echo "NAMES GT7: $nm"; for f in $nm; do cat /home/user/hub/docs/cloud/gate/$f; echo $f >> $R/named_seen; done; break; }
 sleep 10
done
reds > $R/seen_red; cp $R/open.txt $R/seen_open
date -u +%H:%M; cat $R/open.txt; ls $R/ready | tr '\n' ' '; cat $R/status.txt; echo; free -m | awk 'NR==2{print "avail",$7}'
tail -n 400 $R/results.jsonl 2>/dev/null | python3 -c "
import sys,json
L=[json.loads(l) for l in sys.stdin]
for o in [o for o in L if o['rc']!=0 or o['se']][-8:]:
  print('RED',o['end'],o['tree'],o['suite'],'rc',o['rc'],o['secs'],'s se',o['se'],'peak',o['peak'],'|'.join(o['fails'][:4] or o['tail'][-3:])[:500])"
tail -2 /home/user/logs/push.log; tail -3 /home/user/logs/render.err 2>/dev/null
