# Request 1230_122344_dungeons
- lane: dungeons
- branch: claude/prod-dungeons-r29
- commit: 884fbabc567630faab277a73d5a0e45d778afa38
- suites: test_slain_stay_down test_site_composer test_db_posts test_delve_settings test_last_procession test_last_procession_live test_db_bosses_unit test_db_bots

**DUNGEONS.** WIP commit, partly unproved on the PC: if a script does not parse, say so at once and stop.

Beside the suites, one part per seed, each its own job: 
godot --headless --path game --script res://world/dungeons/tests/test_barrow_road.gd -- --seeds=N --skills=steady,careful,novice
for N = 11, 12, 13, 14. Please give all BOT_ROW lines' falls (at_s, room, by, lord, up_hp, back_s), posts, notes, and the PASS/FAIL lines. (test_barrow_road.gd is under game/world/dungeons/tests.)

And: res://world/dungeons/tools/preset_check.gd -- --ids=made_bearers_fire_1,made_bearers_fire_2 (all its lines), and over all six old hand-made places (only faults).
