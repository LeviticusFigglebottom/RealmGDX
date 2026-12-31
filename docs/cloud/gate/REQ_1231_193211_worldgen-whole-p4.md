# Request 1231_193211_worldgen-whole-p4
- lane: worldgen
- branch: claude/prod-worldgen-five-try16-p4
- commit: f1dd6030ba5063bfc95d539f494f5f02f5dd1be7
Number 5 with the cures of 1231_184803 (what of that is not started: leave it, this takes its place). Whole output, FAIL lines uncut.
FIRST:
- every_script_loads (the rest only if this is green)
- mkdir -p /tmp/plans && PD_OUT=/tmp/plans PD_BIG=1 "$GODOT" --headless --path game --script res://world/settlement/tools/zz_plan_dump.gd -- old_empire:1:5 free_cities:3:5   (*.json as plans_<number>.tar.gz on your plans branch)
THEN, parts, any order:
- game/world/settlement/tests/test_towns_whole.gd -- only=old_empire:1,old_empire:2,old_empire:3,old_empire:4
- the same for free_cities, frontier_colonies, dark_age, shattered_provinces (1 to 4 each)
- game/world/settlement/tests/test_settlement_placement.gd, test_hamlets_whole.gd, test_house_trades.gd, test_settlement_people.gd
- game/world/structures/tests/test_quarter_things.gd
