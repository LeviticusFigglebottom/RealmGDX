# Request 1230_170211_dungeons
- lane: dungeons
- branch: claude/prod-dungeons-r29
- commit: 6edb44ee059a6710cbb7da4a68f62f1e5cb5ed21
- suites: test_db_bots test_db_first_room test_db_boss_duels test_last_procession test_barrow_road

**DUNGEONS.** The road of 1230_165409 (696a8a6a) stays as asked: this one has another measure, the two are not to be mixed. First the short ones: test_db_bots (BT9 is new), test_db_first_room, test_last_procession, then test_db_boss_duels. If BT9 is red, stop and say so. Then the road with TEN seeds, one job per seed: godot --headless --path game --script res://world/dungeons/tests/test_barrow_road.gd -- --seeds=N --skills=steady,careful,novice for N = 11 to 20. BOT_ROW lines WHOLE, commit named on each. A red road is expected.
