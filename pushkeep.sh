#!/bin/bash
# keeps push.py alive: a crash is logged and it starts again, taking up what changed in the last ten minutes before it
cd /home/user/w; export PUSH_SINCE=$1
while true; do python3 push.py >> push.log 2>&1; echo "$(date -u +%T) push.py ended, again in 20 s" >> push.log; export PUSH_SINCE=$(($(date +%s)-900)); sleep 20; done
