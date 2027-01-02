#!/bin/bash
# ends on: a red, a request nobody took, inbox or queue changed, few jobs left with new requests, or MAXS. Publishes and heartbeats.
cd /home/user/gt8; touch seen_done seen_req; [ -f hb ] || touch hb; t0=$(date +%s); M=${1:-2400}; H=/home/user/w/hub; g=$H/docs/cloud
while :; do
 ./push.sh x >/dev/null || echo PULL_FAIL
 fin=$(ls done | grep -v toolchain | sort | comm -13 seen_done -); [ -n "$fin" ] && ./pub.sh
 for f in $fin; do case $f in t[e-k].*_as_before|t[e-k].*_again*) ;; t[e-k].*) grep -q 'rc=0 .*se=0' done/$f || { [ -e did_before.$f ] || { touch did_before.$f; sed 's#^/home#REALM_TEST_AS_BEFORE=1 /home#' cmd/$f > jobs/00001_${f}_as_before; }; };; esac; done
 wake=; for f in $fin; do [[ $f == *probe_* ]] && continue; grep -q 'rc=0 .*se=0' done/$f || grep -qx -- "$f" acked || wake="$wake RED:$f"; done
 for f in $(ls done | grep toolchain); do grep -q rc=0 done/$f || wake="$wake TOOLCHAIN:$f"; done
 m=$(cat $g/gate/QUEUE.md $g/INBOX_GT8.md | md5sum); [ "$m" = "$(cat orders.md5 2>/dev/null)" ] || { wake="$wake ORDERS"; echo "$m" > orders.md5; }
 n=$(ls jobs | wc -l); if flock -n disp.lock true; then (setsid nohup ./disp.sh >/dev/null 2>&1 &); echo "DISPATCHER RESTARTED"; fi
 for f in $(ls running); do [ -f logs/$f.log ] && [ $(( $(date +%s)-$(stat -c %Y logs/$f.log) )) -gt 900 ] && ! grep -qx $f stalled 2>/dev/null && { wake="$wake STALL:$f"; echo $f >> stalled; }; done
 for f in $(ls running); do [ -f logs/$f.log ] && [ $(( $(date +%s)-$(stat -c %Y logs/$f.log) )) -gt 150 ] && tail -6 logs/$f.log | grep -q "SCRIPT ERROR" && ! grep -qx "b$f" stalled 2>/dev/null && { wake="$wake BROKE_OFF:$f"; echo "b$f" >> stalled; }; done
 if [ $n -gt 3 ] && [ $(ls running | wc -l) -lt 2 ]; then lone=$((lone+1)); [ $lone = 6 ] && wake="$wake ONE_SLOT_IDLE"; else lone=0; fi
 # requests of the last hours that nobody has named after five minutes
 if [ $n -lt 4 ]; then for q in $(cd $g/gate; ls REQ_1231_18[4-9]* REQ_1231_19* REQ_1231_2* REQ_010* REQ_1[0-9][0-9][0-9]_*  2>/dev/null | awk '/REQ_1231_18[4-9]|REQ_1231_19|REQ_1231_2|REQ_01/' | sort -u); do grep -qx $q seen_req && continue; b=${q#REQ_}; b=${b%.md}; ls $g/gate/RES_${b}* >/dev/null 2>&1 || { wake="$wake OPEN"; echo $q >> seen_req; }; done; fi
 [ $((n + $(ls running | wc -l))) -eq 0 ] && [ $(( $(date +%s)-t0 )) -gt 3400 ] && wake="$wake IDLE"
 if [ $(( $(date +%s) - $(stat -c %Y hb) )) -gt 840 ]; then
  echo "- heartbeat $(date -u +'%F %H:%M') UTC: running $(ls running | paste -sd' '); $n parts waiting" >> $g/STATUS_GT8.md
  ./push.sh "GT8: heartbeat" docs/cloud/STATUS_GT8.md >/dev/null && touch hb; fi
 [ $(( $(date +%s)-t0 )) -gt $M ] && wake="$wake TIME"
 if [ -n "$wake" ]; then date -u; echo "WAKE$wake"; for f in $fin; do echo "DONE $f $(cat done/$f)"; done; ls done | grep -v toolchain | sort > seen_done
  echo "running: $(ls running | xargs) | waiting $n"; free -g | sed -n 2p; exit; fi
 sleep 60
done
