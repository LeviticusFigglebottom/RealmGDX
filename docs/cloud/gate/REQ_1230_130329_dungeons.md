# Request 1230_130329_dungeons
- lane: dungeons
- branch: claude/prod-dungeons-r29
- commit: 7cbf20d4de1fed2983afa3bed32854d734b50508
- suites: test_site_composer

**DUNGEONS.** Takes the place of what was still free in 1230_123510: please run nothing more on c84e4162.

One part per seed, each its own job (one worker may take one):
godot --headless --path game --script res://world/dungeons/tests/test_barrow_road.gd -- --seeds=N --skills=steady,careful,novice
for N = 11, 12, 13, 14. Please give each BOT_ROW's falls (at_s, room, by, lord, up_hp, back_s), posts, notes, and the PASS/FAIL lines.

And: res://world/dungeons/tools/preset_check.gd -- --ids=made_bearers_fire_1,made_bearers_fire_2 (all its lines), and over the six old hand-made places (only faults).
