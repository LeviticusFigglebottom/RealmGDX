# Request 1223_133401_dungeons
- lane: dungeons
- branch: claude/prod-puzzles-by-hand
- commit: 18e7a09fed74f8d3c39a30d1f9d13fb9d687cd0c
- suites: Fresh import first. Run test_site_puzzles_by_hand in full, no REALM_PZ_ variables (42 places are walked; give it 5400 s, or cut it over two workers with REALM_PZ_ONLY=s1 (matches seeds 1, 10, 11, 12), s2, s3, s4, s5, s6, s7, s8, s9, and one each for borrowed drowned house last tower widows; send all PH lines that FAIL in full and the count of PASS), test_site_puzzles, test_valley_site_dungeon_mount, test_site_dungeon_play, test_db_bots, tools/op_lint/op_lint.py.
