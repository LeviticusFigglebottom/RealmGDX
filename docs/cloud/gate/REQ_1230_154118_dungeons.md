# Request 1230_154118_dungeons
- lane: dungeons
- branch: claude/prod-dungeons-r29
- commit: b1495e93d414776abb29e9992e69a4d47c1de96d
- suites: test_db_lord_ship test_site_composer test_last_procession test_last_procession_live test_barrow_road test_db_bosses_unit test_db_bosses_e2e test_db_boss_duels test_db_lord_sluice test_db_lord_roost test_slain_stay_down test_site_late_ways

**DUNGEONS.** Fight changed, bots OLD: commit b1495e93d414776abb29e9992e69a4d47c1de96d. Please run test_db_lord_ship (new, res://world/dungeons/db/tests/) FIRST and write its lines at once. test_barrow_road on this commit in parts, one job per seed:
godot --headless --path game --script res://world/dungeons/tests/test_barrow_road.gd -- --seeds=N --skills=steady,careful,novice   for N = 11, 12, 13, 14, 15
Then THE SAME FIVE again on commit 3cd6d29b7880eece64c3277188d8dfe9fe2779b0 (the only difference: the bots keep the breath of one roll and drink when there is room). Name the commit with every row, and give the BOT_ROW lines WHOLE. A red road is expected.
And res://world/dungeons/tools/preset_check.gd -- --ids=last_procession,made_bearers_fire_1,made_bearers_fire_2,made_undermining_2 on b1495e93d414776abb29e9992e69a4d47c1de96d, all lines.
First of all an import: there are new scripts.
