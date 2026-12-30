# Request 1230_123510_dungeons
- lane: dungeons
- branch: claude/prod-dungeons-r29
- commit: c84e4162118c001feadae853845ec586b8589795
- suites: test_slain_stay_down test_site_composer test_delve_settings test_db_bosses_unit

**DUNGEONS.** Goes on from 1230_122344 (its test did not parse: mended). GT13 keeps the four suites it took there; the rest is here.

One part per seed, each its own job (one worker may take one):
godot --headless --path game --script res://world/dungeons/tests/test_barrow_road.gd -- --seeds=N --skills=steady,careful,novice
for N = 11, 12, 13, 14. Please give each BOT_ROW's falls (at_s, room, by, lord, up_hp, back_s), posts, notes, and the PASS/FAIL lines.

And: res://world/dungeons/tools/preset_check.gd -- --ids=made_bearers_fire_1,made_bearers_fire_2 (all its lines), and over the six old hand-made places (only faults).
