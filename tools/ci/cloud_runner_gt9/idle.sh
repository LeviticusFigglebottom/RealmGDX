#!/bin/bash
# idle.sh <until epoch>: returns on any new or changed request, INBOX or QUEUE, a dead helper, or at the hour
cd /home/user/gt9; s0=$(wc -l < state/seen)
while [ $(date +%s) -lt $1 ]; do sleep 6; [ $(wc -l < state/seen) -gt $s0 ] && break; pgrep -f 'runner.py$' >/dev/null || { echo RUNNER DEAD; break; }; pgrep -f look.sh >/dev/null || { echo LOOK DEAD; break; }; done
date -u; tail -n +$((s0+1)) state/seen | cut -d" " -f2
