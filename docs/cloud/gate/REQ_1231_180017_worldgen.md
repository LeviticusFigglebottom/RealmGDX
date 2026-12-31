# Request 1231_180017_worldgen
- lane: worldgen
- branch: claude/prod-worldgen-five-try13
- commit: b7847016645f653ca1f6a58245b555adc6fb7e0f
Number 5, after the first film of Fenothas: a quay's crane and nets had been camp fires. Replaces the twenty journeys left over in 1230_200256.
FIRST (parts, as many beside each other as you like; whole output, FAIL lines uncut, SCRIPT ERROR lines):
- every_script_loads
- game/world/settlement/tests/test_house_trades.gd
- game/world/settlement/tests/test_towns_whole.gd -- only=old_empire:1,old_empire:2,old_empire:3,old_empire:4
- the same -- only=free_cities:1,free_cities:2,free_cities:3,free_cities:4
- the same -- only=frontier_colonies:1,frontier_colonies:2,frontier_colonies:3,frontier_colonies:4
- the same -- only=dark_age:1,dark_age:2,dark_age:3,dark_age:4
- the same -- only=shattered_provinces:1,shattered_provinces:2,shattered_provinces:3,shattered_provinces:4
THEN
- game/world/settlement/tests/test_hamlets_whole.gd
- game/world/settlement/tests/test_settlement_people.gd, test_settlement_placement.gd
- game/world/structures/tests/test_quarter_things.gd
- mkdir -p /tmp/plans && PD_OUT=/tmp/plans PD_BIG=1 "$GODOT" --headless --path game --script res://world/settlement/tools/zz_plan_dump.gd -- old_empire:1:5   (*.json as plans_<number>.tar.gz on claude/cloud-gt3-plans)
