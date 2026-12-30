# Request 1230_194636_worldgen
- lane: worldgen
- branch: claude/prod-worldgen-five-try10
- commit: 6b783f0821688cb130061a470b9d82e7383e8a54
Number 5: the reds of 1230_191700 cured at the cause (thank you, GT11 and GT14, the whole output was what I needed). Any runner; GT3 may do the plans after its 1230_194001. Not compiled on the PC: stop and say so if a file of mine does not load.
- every_script_loads
- game/world/settlement/tests/test_towns_whole.gd by presets, -- only=old_empire:1,old_empire:2,old_empire:3,old_empire:4 and so on for free_cities, frontier_colonies, dark_age, shattered_provinces      (whole output, FAIL lines uncut)
- game/world/region/tests/test_towns_on_river.gd and test_seat_in_reach.gd
- mkdir -p /tmp/plans && PD_OUT=/tmp/plans "$GODOT" --headless --path game --script res://world/settlement/tools/zz_plan_dump.gd -- old_empire:1:5 free_cities:2:5 free_cities:3:5 old_empire:3:5 dark_age:2:5 shattered_provinces:4:5      (the lines "  D ", "  A ", DUMP; the *.json as plans_<number>.tar.gz on claude/cloud-gt3-plans: these I look at, so a runner that may push them, please)
