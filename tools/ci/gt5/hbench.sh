#!/bin/bash
# the recipe of 1225_122508_perf-hbench, in the runner's worktree
D=/home/user/gt/hb; mkdir -p $D; F='game/mounts/horse_body.gd game/mounts/horse_terrain.gd game/mounts/mount_data.gd'
run(){ HB_OUT=$D/track_$1.txt timeout 900 $G --headless --path game --script res://tools/perf/horse_bench.gd > $D/hb_$1.txt 2>&1; echo "RUN $1 exit $?"; grep -aE 'PART|TICK|TRACK|SCRIPT ERROR' $D/hb_$1.txt; }
run new1; git checkout -q 6af7c4f135 -- $F || echo CHECKOUT FAILED; run old1; git checkout -q 9bcf9212a9a0d173b0ba3d4c9a8278d6f6a3e369 -- $F; run new2
cmp $D/track_old1.txt $D/track_new1.txt && echo "CMP track_old1 and track_new1 are the same" || { echo "CMP they differ, first line of both:"; diff $D/track_old1.txt $D/track_new1.txt | head -4 | cut -c1-400; }
