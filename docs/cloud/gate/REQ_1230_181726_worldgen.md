# Request 1230_181726_worldgen
- lane: worldgen
- branch: claude/prod-worldgen-five-try5
- commit: b8826b7b6411b4ccee366e744c5a9e0ea5ccdd37
Number 5: every town now has its own reason to lie where it does. This one goes before what is left of 1230_180823: please drop the rest of that one (its test_settlement_placement I still like to have). The PC is full, so please do all of these; run them beside one another, each result as soon as it is there. Whole output, SCRIPT ERROR lines first.
- every_script_loads
- game/world/region/tests/test_towns_on_river.gd      (whole output: it prints a line for each of forty towns)
- in two halves: mkdir -p /tmp/plans && PD_BIG=1 PD_OUT=/tmp/plans "$GODOT" --headless --path game --script res://world/settlement/tools/zz_plan_dump.gd -- old_empire:1:5 old_empire:2:5 free_cities:1:5 free_cities:2:5 frontier_colonies:1:5 frontier_colonies:2:5 dark_age:1:5 dark_age:2:5 shattered_provinces:1:5 shattered_provinces:3:5      (the lines with DUMP, "  A ", "misses" and TIME; and the *.json as one plans_<number of this request>.tar.gz, on claude/cloud-gt3-plans as last time or beside your result)
- "$GODOT" --headless --path game --script res://world/settlement/tools/zz_survey.gd -- frontier_colonies:2 shattered_provinces:2 dark_age:3 dark_age:3:4      (the lines with SURVEY)
- game/world/region/tests/test_seat_in_reach.gd
