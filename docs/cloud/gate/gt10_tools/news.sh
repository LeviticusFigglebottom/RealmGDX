#!/bin/bash
# ends as soon as something needs a look
cd /home/user/gt10; S=state/seen; touch $S; R0=$(cat state/reds 2>/dev/null || echo 0); END=$(( $(date +%s) + ${1:-6600} ))
while [ $(date +%s) -lt $END ]; do
  out=""
  if git -C /home/user/RealmGDX fetch -q origin claude/cloud-hub 2>/dev/null; then
    T=$(git -C /home/user/RealmGDX ls-tree -r origin/claude/cloud-hub docs/cloud/gate docs/cloud/INBOX_GT10.md | awk '{print $3,$4}')
    while read h f; do
      grep -qxF "$h $f" $S && continue; echo "$h $f" >> $S; b=${f#docs/cloud/gate/REQ_}
      case $f in
       *REQ_*) old="$out"; X=$(git -C /home/user/RealmGDX show origin/claude/cloud-hub:$f); who=$(echo "$T" | grep -o "RES_${b%.md}[^ ]*" | tr '\n' ' ')
         out+="NEW ${b%.md} $(echo "$X" | grep -m1 '^- branch:' | cut -c10-) | $(echo "$X" | grep -m1 '^- suites:' | cut -c10-260) | RES: $who"; [[ ! -f state/all && "$b" != *perf-days* && "$b" != *lead* && "$b" != *_z-* && "$b" != *gt10* ]] && { echo "$X" | grep -m1 '^- branch' >> logs/waiting.log; echo "${b%.md}" >> logs/waiting.log; out="$old"; } || out+=$'\n';;
       *) out+="CHANGED $f"$'\n';; esac
    done < <(echo "$T" | grep -E 'REQ_|QUEUE.md|INBOX_GT10')
  else echo "$(date -u) fetch failed" >> logs/news.log; fi
  V=$(./verdicts.py | grep -vxFf state/reds.seen); [ $(echo "$V" | grep -c .) -ge 3 ] && { out+="REDS SETTLED: $V"$'\n'; echo "$V" >> state/reds.seen; }
  N=""; [ -n "$N" ] && ! grep -qxF "$(echo "$N" | sed -E "s/ [0-9]+ min,//" | md5sum)" state/r2 2>/dev/null && { echo "$N" | sed -E "s/ [0-9]+ min,//" | md5sum >> state/r2; out+="ROUND2 $(echo "$N" | sed -E 's/ [0-9]+ min,//')"$'\n'; }
  W=$(python3 -c "
import json;d={json.loads(l)['id'] for l in open('results.jsonl')};print(sum(json.loads(l)['id'] not in d for l in open('jobs.jsonl')))")
  if [ $W -le 6 ]; then O=$(python3 round2.py 0 all | sed -E 's/ [0-9]+ min,//'); h=$(echo "$O" | md5sum)
    [ -n "$O" ] && ! grep -qxF "$h" state/open_seen 2>/dev/null && { echo "$h" >> state/open_seen; out+="OPEN: $O"$'\n'; }; fi
  if [ $W -eq 0 ]; then [ -f state/idle ] || { touch state/idle; out+="NOTHING LEFT TO RUN"$'\n'; }; else rm -f state/idle; fi
  [ ! -f state/ready_d5184c24 ] || pgrep -f "runner.py$" >/dev/null || out+="RUNNER IS DOWN"$'\n'
  tail -n 3 logs/runner.log | grep -q 'PUSH FAILED' && out+="PUSH FAILED"$'\n'
  [ -n "$out" ] && { date -u; echo "$out"; exit 0; }
  sleep 180
done; date -u; echo "quiet; $W jobs left"
