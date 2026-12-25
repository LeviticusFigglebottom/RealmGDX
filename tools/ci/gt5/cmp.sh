#!/bin/bash
# cmp.sh A B : the lane's recipe of 1225_115515_perf-same2, in the runner's worktree
D=/home/user/gt/cmp_$1_$2; mkdir -p $D/new $D/old; F="game/world/pois/bodies/poi_body.gd game/world/region/region_design.gd game/world/wild/places/wild_country.gd game/world/wild/places/wild_places.gd"
run(){ for i in 1 2 3; do $G --headless --path game --script res://tools/perf/plan_cmp.gd -- $D/$1 $2 $3 > $D/$1.log 2>&1; grep -q 'CMP done' $D/$1.log && break; done; echo "RUN $1"; grep -aE '^\s*CMP|SCRIPT ERROR' $D/$1.log; }
run new $1 $2; git checkout -q e6a20152c -- $F; run old $1 $2; git checkout -q bd52a9de58f4cb2f545218d73388018f773b72d0 -- $F
echo "DIFF:"; diff -rq $D/old $D/new; r=$?; echo "DIFF said exit code $r"; (cd $D; md5sum old/* new/* | sed 's/^/MD5 /'; wc -l new/* | sed 's/^/WC /')
for f in $D/new/*; do b=$(basename $f); cmp -s $f $D/old/$b || { echo "FIRST DIFFERENCE $b"; diff $D/old/$b $f | head -4 | cut -c1-400; }; done; exit $r
