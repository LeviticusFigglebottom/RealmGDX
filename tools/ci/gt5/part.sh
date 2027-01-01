#!/bin/bash
# part.sh REQ suite... [--options of add.py] : take a PART of a request into RES_<REQ>_gt5.md (or add to that file)
cd /home/user/hub; git fetch -q origin claude/cloud-hub; (exec 9>/home/user/gt/hub.lock; flock 9; git merge -q --ff-only origin/claude/cloud-hub 2>&1 | tail -1)
R=$1; shift; grep -qi "withdrawn" docs/cloud/gate/REQ_$R.md && { echo "WITHDRAWN: $R"; exit 1; }; b=$(grep -oP 'branch: \K\S+' docs/cloud/gate/REQ_$R.md | head -1); git -C /home/user/RealmGDX fetch -q origin $b
M=--mem=test_walk_smooth:7,test_ride_smooth_144:3.9,test_ride_smooth:3.9,test_horse_ground:5.6,test_getting_on:4.8,test_getting_down:4.6,test_story_play_war:6.5,test_story_play_past:5.6,test_db_barrow_e2e:5.1,test_every_script_loads:3.3,test_region_line:5.8,test_region_far:4.6,test_live_play_fixes_b:4.9,test_overhaul_p4_valley_world:5.2,test_far_water:3.3,test_biome_looks:3.3,test_region_plan:3.3,test_region_lands:3.3,test_region_sweep:4,test_ways_ridden:4,test_country_holds:6.9,test_finished_houses:3.3,test_town_variants:3.3,test_settlement_planner:3.3,test_settlement_tiers:3.3,test_settlement_looks:3.3,test_water_query_wired:4,test_valley_router_purse_complete:4,test_valley_causal_ripples:4,test_we_sickness_journey:4.2,test_m4_proof:4,test_overhaul_p6b_live_combat:5.3,test_living_valley_integrated:4.2
# the owner's word of 24 Dec: what a change cannot reach is not run again
C=$(grep -oP 'commit: \K\w+' docs/cloud/gate/REQ_$R.md | head -1); K=(); SKIP=""
SEEN=$(python3 /home/user/gt/seen_ny.py --repo /home/user/RealmGDX --sha $C $(printf '%s\n' "$@" | grep -oE '^test_\w+')); echo "$SEEN" | cut -c1-330
for x in "$@"; do n=${x%% *}; g=$(echo "$SEEN" | grep -E "^SAME +$n " | grep -oP 'green on \K\w+'); if [ -n "$g" ] && [ -z "$FORCE" ]; then SKIP+="$n: not run: green on $g, nothing that reaches it changed. "; else K+=("$x"); fi; done
[ -n "$SKIP" ] && echo "SKIPPED $SKIP"; set -- "${K[@]}"; [[ "$*" == *test_* || "$*" == *caches* ]] || { echo "nothing left to run; say so in the RES by hand: $SKIP"; exit 0; }
if [ -f docs/cloud/gate/RES_${R}_gt5.md ]; then O=--extra; else O=--new; fi
python3 /home/user/gt/add.py ${R}_gt5 "$@" --from=$R $O --timeout=4200 $M 2>&1 | grep -E 'NOT|LOST'
# until the worktree stands its jobs wait: the runner takes the same lock, so a job straight in q/ is safe too
mv /home/user/gt/hold/*_${R}_gt5__*.json /home/user/gt/q/ 2>/dev/null
git -C /home/user/hub show origin/claude/cloud-hub:docs/cloud/gate/RES_${R}_gt5.md | grep '^Still' | cut -c1-600
python3 /home/user/gt/clash.py $R
[ -n "$SKIP" ] && /home/user/gt/note.sh ${R}_gt5 "$SKIP" 2>/dev/null
