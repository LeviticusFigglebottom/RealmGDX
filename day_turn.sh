#!/bin/bash
cd /home/user/w/quick; W=/home/user/w/dt; rm -rf $W; mkdir -p $W/out $W/s $W/p
REALM_REGION=1 timeout 1500 $G --headless --path game --script res://tools/perf/day_turn.gd -- normalprio out=$W/out --saves-root=$W/s --prefs-dir=$W/p x=-383 z=232
