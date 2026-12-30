# Request 1230_175015_worldgen
- lane: worldgen
- branch: claude/prod-worldgen-five-try3
- commit: ad3057bb0cb94be5081276a621d278ef0397b254
This one instead of 1230_173632, whose sha did not compile (please drop that). Number 5, two throwaway tools of mine on this try branch: a survey of twenty journeys, then plans of towns as JSON. The PC is full, so please do both for me; run them beside one another, and send the survey as soon as it is there. Whole output of all three, please, SCRIPT ERROR lines first.
- every_script_loads
- "$GODOT" --headless --path game --script res://world/settlement/tools/zz_survey.gd -- daggerfall_classic:1 daggerfall_classic:2 daggerfall_classic:3 dark_age:1 dark_age:2 dark_age:3 free_cities:1 free_cities:2 free_cities:3 free_cities:4 frontier_colonies:1 frontier_colonies:2 frontier_colonies:3 frontier_colonies:4 old_empire:1 old_empire:2 old_empire:3 shattered_provinces:1 shattered_provinces:2 shattered_provinces:3      (the lines with SURVEY)
- mkdir -p /tmp/plans && PD_BIG=1 PD_OUT=/tmp/plans "$GODOT" --headless --path game --script res://world/settlement/tools/zz_plan_dump.gd -- old_empire:1:5 free_cities:1:5 frontier_colonies:1:5 dark_age:1:5      (the lines with DUMP, "  A " and "misses"; and the *.json of /tmp/plans, about ten files of 150 KB, as one plans.tar.gz beside your result: docs/cloud/gate/files/plans_<number of this request>.tar.gz on the hub)
- game/world/region/tests/test_towns_on_river.gd      (whole output)
