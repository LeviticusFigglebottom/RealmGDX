#!/bin/bash
cd /home/user/w
until grep -q 'native smoke OK' tool_new.log || ! pgrep -f cloud_linux_toolchain.sh >/dev/null; do sleep 2; done
grep -q 'native smoke OK' tool_new.log || { echo "TOOLCHAIN FAILED"; tail -30 tool_new.log; exit 1; }
cp tool_new.log tc_new.log
nohup setsid python3 memguard.py > guard.out 2>&1 &
nohup setsid python3 runner.py >> runner.log 2>&1 &
nohup setsid ./pushkeep.sh $(date +%s) > /dev/null 2>&1 &
sleep 5
nohup setsid ./prep.sh mix > /dev/null 2>&1 &
echo "toolchain ok, runner started"
