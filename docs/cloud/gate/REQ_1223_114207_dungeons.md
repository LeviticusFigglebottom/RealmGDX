# Request 1223_114207_dungeons
- lane: dungeons
- branch: claude/prod-moments-one
- commit: 96cb37634bc7f20c7a189ac2e4a95130abab3607
- suites: branch claude/prod-moments-one at 96cb37634bc7f20c7a189ac2e4a95130abab3607. FIRST and as a part as soon as it is done: res://world/dungeons/tests/test_site_moments.gd -- --seeds=2 --only=KIND, one run each for mine, siege_tunnel, crypt, haunted_manor, delve_hold, vault_library, fey_hollow, lair, cult_shrine, insect_hive, smugglers_cove, barrow (whole lines of every FAIL). Then its plants (named in the file's head) on --only=mine, crypt or haunted_manor as they fit: each must go red. THEN: test_site_dungeon_plan, _build, _play, _entrance, test_site_puzzles, test_barrow_halls, test_db_site_after, test_valley_site_dungeon_mount, the site save suites; data_tools_ci.sh, op_lint, blueprint_lint, save_audit.
