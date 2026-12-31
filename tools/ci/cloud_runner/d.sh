#!/bin/bash
# d.sh WAKEFILE: digest: the wake, what is free, what runs, waits
grep -v '^ls:' "$1" | cut -c1-${2:-700}; date -u +%H:%M; /home/user/gt7/who.sh | cut -c1-140 | grep -E "p4|rooms" | tail -${3:-14}; cd /home/user/gt7/jobs; echo "RUN: $(ls *.run 2>/dev/null | sed -E 's/^.*_gt7_//;s/.json.run//' | cut -c1-60 | tr '\n' ' ')"; echo "WAIT $(ls *.json 2>/dev/null | wc -l): $(ls *.json 2>/dev/null | sed -E 's/^.*_gt7_//;s/.json//' | cut -c1-45 | tr '\n' ' ')"; cat /home/user/logs/build_fail 2>/dev/null; tail -2 /home/user/logs/push.log
