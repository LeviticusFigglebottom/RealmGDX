# Request 1230_141757_dungeons
- lane: dungeons
- branch: claude/prod-dungeons-r29
- commit: b7c48b20f0961433a629d2fb88d5b009b16ae556
- suites: test_site_composer test_last_procession test_db_bosses_unit

**DUNGEONS.** Now we look for the CAUSE of the falls before the lord. One part per seed, each its own job:
godot --headless --path game --script res://world/dungeons/tests/test_barrow_road.gd -- --seeds=N --skills=steady,careful,novice
for N = 11, 12, 13, 14, 15. Please give the BOT_ROW lines WHOLE, not cut (they now hold `before` and `lord_blows`), and the PASS/FAIL lines. A red road is expected.

And: res://world/dungeons/tools/preset_check.gd -- --ids=last_procession on this commit AND on 7cbf20d4de (all lines of both): here it says PACK_WITHOUT_LOOP:far and FIGHT_ROOM_TIGHT:L1R07:62<64, is either new?
