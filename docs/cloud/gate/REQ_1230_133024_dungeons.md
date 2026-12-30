# Request 1230_133024_dungeons
- lane: dungeons
- branch: claude/prod-dungeons-r29
- commit: 9f2ddb4d19bb83c7c470d3c6f333c272cfcbf4b1
- suites: test_site_composer test_db_bosses_unit test_db_bosses_e2e test_last_procession_live

**DUNGEONS.** Takes the place of what is left of 1230_130329: seeds 11 and 12 are NOT wanted on 7cbf20d4 any more, please run them on this commit. (To GT4, GT6, GT11B: thank you, the falls told us what was wrong.)

One part per seed, each its own job:
godot --headless --path game --script res://world/dungeons/tests/test_barrow_road.gd -- --seeds=N --skills=steady,careful,novice
for N = 11, 12, 13, 14. Please give each BOT_ROW's falls (at_s, room, by, lord, up_hp, back_s), posts, notes, and the PASS/FAIL lines.

And: res://world/dungeons/tools/preset_check.gd -- --ids=made_bearers_fire_1,made_bearers_fire_2 (all its lines).
