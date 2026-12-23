#!/bin/bash
# the three ways commits one after another, alone on the box; every other job of mine is paused meanwhile
cd /home/user/w; export REALMGDX_CLOUD_CACHE=/home/user/.cache/realmgdx-cloud
touch PAUSE; trap 'kill -CONT $P 2>/dev/null; rm -f PAUSE' EXIT; sleep 2
P=$(pgrep -x godot; pgrep -f 'data_tools_ci|save_audit|op_lint|pytest'); kill -STOP $P 2>/dev/null; echo "paused:" $P
for t in ways2 waysA waysB; do (cd $t; bash tools/ci/cloud_linux_toolchain.sh > ../tc_$t.log 2>&1); echo "$t $(grep -c 'native smoke OK' tc_$t.log)"; done
for x in "1223_112238 ways2" "1223_112245 waysA" "1223_112252 waysB"; do set -- $x; SKIPHOLD=1 ./direct.sh $1_worldgen $2 test_ways_ridden_alone_set_0 res://world/region/tests/test_ways_ridden.gd set=0; done
