# Request 1230_200256_worldgen
- lane: worldgen
- branch: claude/prod-worldgen-five-try12
- commit: 508504155c899ba885ec5a2bdf58748a54d596b3
Number 5: takes the place of 1230_195539 for its towns_whole and the plan round not yet begun (Fenothas' plan has arrived, thank you). test_quarter_things, towns_on_river, seat_in_reach and town_inn_bed of 1230_195539 are still of use there, they need not run again here.
FIRST, the window waits for it: game/world/settlement/tests/test_towns_whole.gd -- only=old_empire:1      (whole output, FAIL lines uncut)
- every_script_loads
- mkdir -p /tmp/plans && PD_OUT=/tmp/plans PD_BIG=1 "$GODOT" --headless --path game --script res://world/settlement/tools/zz_plan_dump.gd -- old_empire:1:5      (lines "  A ", DUMP; *.json as plans_<number>.tar.gz on claude/cloud-gt3-plans)
- then free_cities:2:5 free_cities:3:5 old_empire:3:5 (a second archive)
- test_towns_whole.gd by presets, four journeys each: old_empire, free_cities, frontier_colonies, dark_age, shattered_provinces
- game/world/settlement/tests/test_settlement_placement.gd (its lines with "off its land" uncut)
