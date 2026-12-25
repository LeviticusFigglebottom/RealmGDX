#!/bin/bash
# exits on: new request / inbox / queue change / a finished job not yet seen / MAXS seconds. Heartbeat every 15 min.
cd /home/user/gt8; touch seen_req seen_done; [ -f hb ] || touch hb; t0=$(date +%s); M=${1:-3000}
while :; do
 flock push.lock git -C /home/user/w/hub -c user.name=LeviticusFigglebottom -c user.email=LeviticusFigglebottom@users.noreply.github.com pull -q --rebase --autostash origin claude/cloud-hub || echo "PULL FAIL"
 g=/home/user/w/hub/docs/cloud
 ls $g/gate | grep ^REQ_ > req.now; cat $g/gate/QUEUE.md $g/INBOX_GT8.md | md5sum >> req.now; sort -o req.now req.now
 new=$(comm -13 seen_req req.now); fin=$(ls done | sort | comm -13 seen_done -)
 [ -n "$fin" ] && ./pub.sh
 imp=; for f in $fin; do case $f in v7.byhand*|v5.*) continue;; *toolchain) grep -q "rc=0" done/$f || imp="$imp $f"; continue;; s[a-z].BASE_REGION_0_*) python3 whose.py; grep -hE "^. ${f#*_REGION_0_} .*(SWITCH.S|no verdict yet)" notes_*switch* >/dev/null && imp="$imp $f"; continue;; o3.*|sb.*|sc.test_sk_magic_saves) [ "${f}" = sc.test_sk_magic_saves ] && imp="$imp $f"; continue;; sc.*|sd.*|se.*|sf.*|*_plant_*|*BASE_*) continue;; esac; grep -q "rc=0 .*se=0" done/$f || imp="$imp $f"; done
 for q in $new; do [ -f $g/gate/$q ] && grep -qE "claude/(pc-playtest3|prod-motion-shoulders|prod-weapons-aim|prod-ui-player-words)" $g/gate/$q && ! ls $g/gate/RES_${q:4:${#q}-7}* >/dev/null 2>&1 && imp="$imp PRIORITY:$q"; done
 [ $(ls jobs running | grep -c "\.") -lt 2 ] && imp="$imp low"
newo=$(for q in $new; do [ -f $g/gate/$q ] && ! ls $g/gate/RES_${q:4:${#q}-7}* >/dev/null 2>&1 && echo $q; done | grep -E "dungeons$([ $(ls jobs | wc -l) -lt 3 ] && echo "|weapons|motion|country|look|worldgen|nature|perf|slopes|playtest")"); [ -f SWITCH_FIRST ] && newo=$(echo "$newo" | grep switch); wake="$imp$newo$(echo "$new" | grep -E "^[0-9a-f]{32} ")"
 if [ $(( $(date +%s) - $(stat -c %Y hb) )) -gt 900 ]; then
  echo "- heartbeat $(date -u +'%F %H:%M') UTC: running $(ls running | paste -sd' '); $(ls jobs | wc -l) parts waiting" >> $g/STATUS_GT8.md
  ./push.sh "GT8: heartbeat" docs/cloud/STATUS_GT8.md >/dev/null && touch hb; fi
 if [ -n "$wake" ] || [ $(( $(date +%s)-t0 )) -gt $M ]; then
  cp req.now seen_req; ls done | sort > seen_done
  date -u; echo "NEW: $new"; for f in $fin; do echo "DONE $f $(cat done/$f)"; done
  echo "running: $(ls running | paste -sd' ')  waiting: $(ls jobs | wc -l)"; exit; fi
 sleep 180
done
