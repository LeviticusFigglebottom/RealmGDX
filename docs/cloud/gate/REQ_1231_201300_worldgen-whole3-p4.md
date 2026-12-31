# Request 1231_201300_worldgen-whole3-p4
- lane: worldgen
- branch: claude/prod-worldgen-five-try19-p4
- commit: 25cb59c477e8323d867a94a8341c05b877758f4d
Number 5 with the cures of 1231_200036, which did not load (what of that is not started: leave it, this takes its place). Whole output, FAIL lines uncut.
FIRST:
- every_script_loads (the rest only if this is green)
- mkdir -p /tmp/plans && PD_OUT=/tmp/plans PD_BIG=1 "$GODOT" --headless --path game --script res://world/settlement/tools/zz_plan_dump.gd -- old_empire:1:5 free_cities:3:5   (*.json as plans_<number>.tar.gz on your plans branch)
THEN, parts, any order:
- game/world/settlement/tests/test_towns_whole.gd -- only=old_empire:1,old_empire:2,old_empire:3,old_empire:4
- the same for free_cities, frontier_colonies, dark_age, shattered_provinces (1 to 4 each)
- game/world/settlement/tests/test_settlement_placement.gd, test_hamlets_whole.gd, test_house_trades.gd, test_settlement_people.gd
- game/world/structures/tests/test_quarter_things.gd
