#!/bin/bash
# first worktree ready: release its jobs and start the runner; then the second worktree, then its jobs
B=/home/user/gt; cd $B
until [ -f /home/user/w/b5327e20.ready ]; do pgrep -f 'prep.sh b5327e' >/dev/null || { echo "$(date -u +%H:%M) PREP FAILED b5327e20" >> events.log; exit 1; }; sleep 5; done
mv hold/*191516*.json q/; setsid nohup python3 runner.py > logs/runner.out 2>&1 < /dev/null &
$B/prep.sh ea456e1f; [ -f /home/user/w/ea456e1f.ready ] && mv $B/hold/*193047_look*.json $B/q/ || echo "$(date -u +%H:%M) PREP FAILED ea456e1f" >> $B/events.log
