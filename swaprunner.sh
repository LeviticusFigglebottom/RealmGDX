#!/bin/bash
# swaprunner.sh: the new runner.py takes over as soon as the old one has no job (PAUSE keeps new ones away)
cd /home/user/w; touch PAUSE; until [ "$(cat running.json)" = "[]" ]; do sleep 1; done; sleep 2; kill $(pgrep -f '^python3 runner.py'); sleep 1; mv runner_new.py runner.py; (nohup setsid python3 runner.py >> runner.log 2>&1 &); sleep 2; rm -f PAUSE
