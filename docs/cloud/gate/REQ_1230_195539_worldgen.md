# Request 1230_195539_worldgen
- lane: worldgen
- branch: claude/prod-worldgen-five-try11
- commit: 9e2ae93ed5364ddaab0ddcbdc0b64fbabac01765
Number 5: takes the place of 1230_194636 (what of that one is not begun may be left; its loads and its towns_whole parts already running are still of use). First the plan of old_empire:1:5: the window waits for it. Not compiled on the PC: stop and say so if a file of mine does not load.
- mkdir -p /tmp/plans && PD_OUT=/tmp/plans PD_BIG=1 "$GODOT" --headless --path game --script res://world/settlement/tools/zz_plan_dump.gd -- old_empire:1:5      (the lines "  D ", "  A ", DUMP, any SCRIPT ERROR; the *.json as plans_<number>.tar.gz on claude/cloud-gt3-plans)
- then the same for free_cities:2:5 free_cities:3:5 old_empire:3:5 dark_age:2:5 shattered_provinces:4:5 (a second archive)
- every_script_loads
- game/world/settlement/tests/test_towns_whole.gd by presets, -- only=old_empire:1,old_empire:2,old_empire:3,old_empire:4 and so on for free_cities, frontier_colonies, dark_age, shattered_provinces      (whole output, FAIL lines uncut)
- game/world/structures/tests/test_quarter_things.gd
- game/world/region/tests/test_towns_on_river.gd and test_seat_in_reach.gd
- game/tests/townlife/test_town_inn_bed.gd seed=1 let=1
