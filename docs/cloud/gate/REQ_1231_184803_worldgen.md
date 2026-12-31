# Request 1231_184803_worldgen
- lane: worldgen
- branch: claude/prod-worldgen-five-try14-p4
- commit: 6ab138cb723658dadfc66e107e70c5d060876e98
Number 5 with the cures of the first four parts of 1231_180017 (whatever of that is not started yet: leave it, this takes its place).
FIRST, short ones:
- mkdir -p /tmp/plans && PD_OUT=/tmp/plans PD_BIG=1 "$GODOT" --headless --path game --script res://world/settlement/tools/zz_plan_dump.gd -- old_empire:1:5 free_cities:3:5 old_empire:3:5   (*.json as plans_<number>.tar.gz on claude/cloud-gt3-plans, as before)
- "$GODOT" --headless --path game --script res://world/settlement/tools/zz_dbg7.gd   (whole output)
- "$GODOT" --headless --path game --script res://world/settlement/tools/zz_dbg6.gd   (whole output)
- every_script_loads
THEN (parts, whole output, FAIL lines uncut):
- game/world/settlement/tests/test_house_trades.gd
- game/world/settlement/tests/test_towns_whole.gd -- only=old_empire:1,old_empire:2,old_empire:3,old_empire:4
- the same for free_cities, frontier_colonies, dark_age, shattered_provinces (1 to 4 each)
- game/world/settlement/tests/test_hamlets_whole.gd, test_settlement_people.gd, test_settlement_placement.gd
- game/world/structures/tests/test_quarter_things.gd
