# Request 1230_111443_dungeons
- lane: dungeons
- branch: claude/prod-dungeons-r29
- commit: 38f788554163f6b0a4ab76a23c3dd6c9c6b9849e
- suites: test_site_puzzles test_site_composer test_delve_settings test_last_procession test_last_procession_live test_valley_site_dungeon_mount test_db_posts test_db_posts_e2e test_db_site_after test_db_kinds_e2e test_db_bosses_e2e test_life_dungeon_defeat test_delve_loops

**DUNGEONS, in this order please. Test and tools only, no baking.**
- 1. The road of the Last Procession, one job a seed (any runner takes any seed): REALM_BOTS_VERBOSE=1 godot --headless --path game --script res://world/dungeons/tests/test_barrow_road.gd -- --seeds=N --skills=steady,careful,novice for N = 11, 12, 13, 14, 15, 16. Give of each job every [PASS] and [FAIL] line, the BOT_TABLE, and of every BOT_ROW the fields skill, seed, ended, deaths, boss_reached, boss_slain, falls. If one ends stuck: the last 30 lines that begin with "  bot" or "   task" as well. (One seed alone may miss the bar for steady, 0.34 falls a journey: that bar is over all seeds, say the falls.)
- 2. godot --headless --path game --script res://world/dungeons/tools/preset_check.gd (no ids: all), and once with -- --ids=made_bearers_fire_1 : every line but "ok" ones, and the last. New is the row "shortcut": SHORTCUT_BLOCKED names a door that opens from its deep side and cannot be walked through both ways. An old place may well show one: tell all.
- 3. The suites above. Compare a red one with claude/one before it is called mine.
