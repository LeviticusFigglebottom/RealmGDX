# Request 1231_225457_worldgen-whole8-p4
- lane: worldgen
- branch: claude/prod-worldgen-five-try30-p4
- commit: 5d93e0e7e307325ab0c9afee4663a23f0a5e6405
Number 5 with the cures of 1231_221950; this takes the place of what is left of that request. Whole output, FAIL lines uncut.
FIRST:
- every_script_loads
- mkdir -p /tmp/plans && PD_OUT=/tmp/plans PD_BIG=1 "$GODOT" --headless --path game --script res://world/settlement/tools/zz_plan_dump.gd -- old_empire:1:5   (*.json as plans_<number>.tar.gz on your plans branch)
THEN, parts, any order, by as many runners as like:
- game/world/settlement/tests/test_towns_whole.gd -- only=old_empire:1,old_empire:2,old_empire:3,old_empire:4
- the same for free_cities, frontier_colonies, dark_age, shattered_provinces (1 to 4 each)
- game/world/settlement/tests/test_settlement_placement.gd
- game/world/settlement/tests/test_hamlets_whole.gd
- game/world/settlement/tests/test_house_trades.gd, test_settlement_people.gd
- game/world/structures/tests/test_quarter_things.gd, game/world/region/tests/test_biome_looks.gd
