#!/bin/bash
# restart.sh: with everything on hold, wait until no game runs, start the runner anew, let the queue go
cd /home/user/w; until ! pgrep -f 'godot --headless.*--script' >/dev/null; do sleep 1; done; sleep 6
pgrep -f 'godot --headless.*--script' >/dev/null && { echo missed; exit 1; }
kill $(pgrep -f '^python3 bin/run_new.py'); sleep 1; setsid nohup python3 bin/run_new.py >> run.log 2>&1 < /dev/null &
sleep 3; cd /home/user/w; bin/hold.py off 0; sleep 15; echo restarted; cat state; tail -6 run.log
