# Request 1223_150917_dungeons
- lane: dungeons
- branch: claude/prod-puzzles-by-hand
- commit: 8ecc7f9daeb741dfbe4d499aa12608221f618336
- suites: claude/prod-puzzles-by-hand 8ecc7f9da, the last commit before READY; fresh import first. In 1223_142348 leave out whatever has not begun: this replaces it. (1) res://world/dungeons/tests/test_near_things.gd, plain and with -- --plant=tube (NT1 and NT3 must be red with it). (2) test_site_closed.gd -- seeds=6 (all kinds; cut in parts by kinds=a,b,c as you like). (3) test_site_puzzles_by_hand.gd, all seeds, in parts as in 1223_142348. (4) test_site_puzzles, test_valley_site_dungeon_mount, test_site_dungeon_play, test_site_presets, test_db_bots, test_tight_camera, test_vault_interior_cut. (5) op_lint. Whole FAIL lines and SCRIPT ERROR lines.
