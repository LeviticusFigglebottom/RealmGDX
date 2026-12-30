#!/bin/bash
# bis.sh <tree> <sha>... : the grip test on one commit after the other
cd /home/user/w; t=$1; shift
for s in "$@"; do full=$(git -C core rev-parse $s); ./hop.sh $t $full | cut -c1-90; while [ ! -f tc_$t.log ]; do sleep 3; done; python3 add.py 003 probe_grip /home/user/w/$t "test_hand_grip#$s" >/dev/null; until [ -f res/probe_grip/test_hand_grip.$s.json ]; do sleep 3; done; echo "$s: $(tail -1 res/probe_grip/test_hand_grip.$s.log) $(grep -h FAILED res/probe_grip/test_hand_grip.$s.log | cut -c1-90)"; done
