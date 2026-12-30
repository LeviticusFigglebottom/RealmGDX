# Request 1230_165409_dungeons
- lane: dungeons
- branch: claude/prod-dungeons-r29
- commit: 696a8a6a285c1b145974c4ec12d12e9851138641
- suites: test_slain_stay_down test_db_lord_ship test_site_late_ways test_db_posts test_db_posts_e2e test_barrow_road

**DUNGEONS.** First the short ones: test_slain_stay_down (SD4 is new: the lord's fire), test_db_lord_ship (SH7 has one line more), test_site_late_ways, test_db_posts, test_db_posts_e2e. Then the road once more, one job per seed: godot --headless --path game --script res://world/dungeons/tests/test_barrow_road.gd -- --seeds=N --skills=steady,careful,novice for N = 11, 12, 13, 14, 15. BOT_ROW lines WHOLE, commit named. A red road is expected.
