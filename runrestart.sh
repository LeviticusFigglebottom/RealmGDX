#!/bin/bash
# runrestart.sh: starts a new runner (new budget) as soon as the old one has no job; PAUSE keeps new jobs away till then
cd /home/user/w; until [ -e res/0101_001720_dungeons-t44-p4_gt3/test_db_barrow_refuge.json ]; do sleep 2; done; touch PAUSE; until [ "$(cat running.json)" = "[]" ]; do sleep 1; done; sleep 2; kill $(pgrep -f '^python3 runner.py'); sleep 1; (nohup setsid python3 runner.py >> runner.log 2>&1 &); sleep 2; rm -f PAUSE PAD; python3 peaks.py
