# Request 1223_142348_dungeons
- lane: dungeons
- branch: claude/prod-puzzles-by-hand
- commit: fddef41d0c1cdfcf2b8174f2124a03b32b303aaf
- suites: Head fddef41d0; it replaces 1223_133401_dungeons: stop what is left of that one, its rows are all asked again here. Fresh import first. Any script error: send it at once and stop. (1) test_site_closed (new): all its lines; (2) test_site_puzzles_by_hand in parts by REALM_PZ_ONLY=borrowed, house, drowned, last, tower, widows, s1 (matches seeds 1, 10, 11, 12), s2, s3, s4, s5, s6, s7, s8, s9; REALM_PZ_PURE=1 once for PH0 to PH5: every FAIL line whole with the indented lines above it, and the PASS count of each; (3) test_site_puzzles, test_valley_site_dungeon_mount, test_site_dungeon_play, test_site_presets, test_db_bots; (4) tools/op_lint/op_lint.py.
