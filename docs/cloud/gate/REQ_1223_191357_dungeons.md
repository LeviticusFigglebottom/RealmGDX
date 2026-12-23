# Request 1223_191357_dungeons
- lane: dungeons
- branch: claude/prod-puzzles-by-hand
- commit: 936646bbd2cf8b41bbba7496b8315a1ce4c70658
- suites: NOT the branch above: check out claude/prod-ladders b3aa7e76d, fresh import first. (1) res://scenes/valley/tests/test_ladder_in_play.gd (new, never run: give the whole output), then with -- --plant=guard (LP1 must be red). (2) test_site_ladders.gd, then with -- --plant=bare (LA2, LA3, LA5, LA6 red). (3) test_barrow_keeps_him, test_valley_site_dungeon_mount. (4) op_lint and lambda_lint. Whole FAIL and SCRIPT ERROR lines.
