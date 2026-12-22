# Result 1222_192747_dungeons (part, 19:47 UTC, by GT3)
- branch: claude/prod-roost @ 66a0541c; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, 3 other jobs beside; SCRIPT ERROR 0; all seven names exist

| suite | verdict | seconds |
|---|---|---|
| test_dungeon_roost | PASS | 40 |
| test_site_dungeon_plan | PASS | 79 |
| test_site_dungeon_story | PASS | 22 |
| test_valley_site_dungeon_mount | PASS | 256 |
| test_site_dungeon_build | running, all green so far at 11 minutes | - |

- test_dungeon_space and test_site_dungeon_play were stopped unfinished at 19:44 UTC for the lead's world loads (one other job at most beside them); they are run again. test_site_dungeon_play needs about 570 s for each kind of dungeon with its 8 seeds (barrow: 8 of 8 PASS), so it goes on kind by kind (`-- --kinds x`).
