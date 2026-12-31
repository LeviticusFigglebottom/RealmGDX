#!/bin/bash
# chain.sh : trees named in tc_queue, one at a time, then .go
cd /home/user/w
while true; do
  for t in $(cat tc_queue); do
    [ -f $t/.go ] || grep -q "FAILED $t$" tc_fail tc_fail.seen 2>/dev/null && continue
    if [ "$t" = fed5ee5c ]; then while ! grep -qE 'native smoke OK|\] ERROR' tc_$t.log; do sleep 3; done
    else while [ $(awk '/MemAvailable/{print int($2/1024)}' /proc/meminfo) -lt 8300 ]; do sleep 3; done; [ -f $t/.go ] && continue; grep -qw $t tc_queue || continue; bash $t/tools/ci/cloud_linux_toolchain.sh > tc_$t.log 2>&1; fi
    grep -q 'native smoke OK' tc_$t.log && touch $t/.go || echo "FAILED $t" >> tc_fail
  done; sleep 5
done
