# Request 1230_180823_worldgen
- lane: worldgen
- branch: claude/prod-worldgen-five-try4
- commit: 3d04f91a1e3f64a4b2f381c3fe45004a67862dce
Number 5 again, two throwaway tools of mine on this try branch. Thank you for the last round: it was quick and exact. The PC is full, so please do all of these for me; run them beside one another, each result as soon as it is there. Whole output, SCRIPT ERROR lines first.
- every_script_loads
- "$GODOT" --headless --path game --script res://world/settlement/tools/zz_survey.gd -- frontier_colonies:2 shattered_provinces:2 dark_age:3 dark_age:3:4      (the lines with SURVEY)
- mkdir -p /tmp/plans && PD_BIG=1 PD_OUT=/tmp/plans "$GODOT" --headless --path game --script res://world/settlement/tools/zz_plan_dump.gd -- old_empire:1:5 free_cities:1:5 frontier_colonies:1:5 dark_age:1:5 shattered_provinces:3:5      (the lines with DUMP, "  A " and "misses"; and the *.json as one plans_<number of this request>.tar.gz, on claude/cloud-gt3-plans as last time or beside your result)
- game/world/region/tests/test_towns_on_river.gd      (it did not load last time; it does now)
- game/world/settlement/tests/test_settlement_placement.gd
