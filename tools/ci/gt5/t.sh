#!/bin/bash
# t.sh REQ POS : take a request with the suites as its REQ names them, at place POS (sorts among 5_...), usual memory per suite
cd /home/user/gt; R=$1; S=$(git -C /home/user/hub show origin/claude/cloud-hub:docs/cloud/gate/REQ_$R.md | grep -oP 'suites: \K.*')
L=(); for s in $S; do [[ $s == test_* || $s =~ ^(caches|op_lint|data_tools)$ ]] || s=test_$s
 if [ $s = test_ways_ridden ]; then for i in 0 1 2 3 4 5 6; do L+=("test_ways_ridden -- set=$i"); done; else L+=("$s"); fi; done
./take.sh $R "${L[@]}" --timeout=${3:-2700} --prio=6 --mem=test_every_script_loads:2.3,test_region_line:5,test_region_far:4.6,test_over_the_way:2.4,test_live_play_fixes_b:4.9,test_overhaul_p4_valley_world:4.9,test_far_water:2.3,test_biome_looks:2.3,test_land_haze:2.3,test_region_plan:2.2,test_region_sweep:4,test_ways_ridden:4 2>&1 | grep -v utostash
for d in hold q; do for f in $d/6_*_$R*; do [ -e "$f" ] || continue; i=$(basename $f | cut -d_ -f3); mv $f $d/5_1798072442_$2${i}_${f#*_*_*_}; done; done; ls hold q | grep -c $R
