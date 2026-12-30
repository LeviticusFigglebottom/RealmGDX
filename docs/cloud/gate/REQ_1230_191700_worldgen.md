# Request 1230_191700_worldgen
- lane: worldgen
- branch: claude/prod-worldgen-five-try8
- commit: 94d2d137f1f822958ad6f66fd922b057af128eb9
Number 5, one step on from 1230_190413 (that one stays wanted: its forms, its first town old_empire:1 and test_towns_on_river; its other nine journeys you may drop, they come here again). Not compiled on the PC: every_script_loads first, and stop there if a file of mine does not load.
- every_script_loads
- "$GODOT" --headless --path game --script res://world/settlement/tools/zz_survey.gd -- x:20:5:small:hot x:20:2:small:hot x:20:3:small:hot, and in as many parts as you like the twenty: old_empire, free_cities, frontier_colonies, dark_age, shattered_provinces, each :1 :2 :3 :4      (the lines with SURVEY; I look for "ruled realm share", the largest first)
- game/world/settlement/tests/test_towns_whole.gd in parts by -- only=... , the same twenty (old_empire:1,old_empire:2 and so on; whole output, it is new and will be red: I want its lines)
- mkdir -p /tmp/plans && PD_OUT=/tmp/plans "$GODOT" --headless --path game --script res://world/settlement/tools/zz_plan_dump.gd -- s:1:x s:2:x s:7:x      (without PD_BIG; the lines "  D ", "  A ", DUMP; the *.json as plans_<number>.tar.gz)
