#!/bin/bash
# stop only my driver and its running suites, requeue those, start again
cd /home/user/gt7; p=$(pgrep -f '^python3 /home/user/gt7/run.py'); [ -n "$p" ] && kill $p; sleep 1
pkill -f '^timeout --kill-after=15 '; sleep 2
for f in jobs/*.run; do [ -e "$f" ] && mv "$f" "${f%.run}"; done
nohup setsid python3 /home/user/gt7/run.py >> /home/user/logs/run.log 2>&1 &
