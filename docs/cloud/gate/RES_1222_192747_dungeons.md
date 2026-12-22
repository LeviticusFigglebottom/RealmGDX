# Result 1222_192747_dungeons (part, 20:04 UTC, by GT3)
- branch: claude/prod-roost @ 66a0541c; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, 3 other jobs beside; SCRIPT ERROR 0; all seven names exist

| suite | verdict | seconds |
|---|---|---|
| test_dungeon_roost | PASS | 40 |
| test_site_dungeon_plan | PASS | 79 |
| test_site_dungeon_story | PASS | 22 |
| test_valley_site_dungeon_mount | PASS | 256 |
| test_site_dungeon_build | PASS 52/52 | 1096 |
| test_dungeon_space | PASS 18/18 | 551 |
| test_site_dungeon_play | 1 of 13 kinds: barrow 8 of 8 PASS (570 s) | - |

- test_site_dungeon_play is too long for one run here: 13 kinds with 8 seeds each, up to about 570 s a kind on 4 busy cores. It goes on kind by kind after the lead's world loads (`-- --kinds x`), with the seeds as they are.
