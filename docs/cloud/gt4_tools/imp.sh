#!/bin/bash
# imp.sh TREE PRIO: hold jobs of PRIO and lower until TREE is imported
cd /home/user/w; bin/hold.py on $2
until [ -f $1/.go ] || grep -q "$1" tc_fail tc_fail.seen 2>/dev/null; do sleep 4; done
sleep 15; bin/hold.py off $2; date -u +%H:%M; cat state
