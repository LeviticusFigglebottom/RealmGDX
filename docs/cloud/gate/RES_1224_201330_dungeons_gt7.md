# RES 1224_201330_dungeons_gt7
- **FINAL**, GT7, 2026-12-24 22:58 UTC. claude/prod-geode-blight a30b3cc97. **Taken by GT7, 20:15 UTC: test_site_dungeon_plan, test_site_dungeon_build, test_room_blueprints, test_site_kept, test_site_presets.** What is not named here is not mine.
- Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME per run, up to 3 jobs beside; extensions built from the branch's own sources.
- **5 green, 1 red.** SCRIPT ERROR lines: 0. Orphan or leak lines: 0 suites.

- `test_site_kept` is on no path of a30b3cc97; it did not run.
- `test_site_dungeon_build` was cut by this runner's 1800 s, not by a fault: 17 of its kinds were through, geode and blight among them, 68 rows, all PASS. The kinds left run as part2 and part3 (`--kinds`).

## Red
- `test_site_dungeon_build` rc 124 (guard: cut for time), 1801 s, 0 SCRIPT ERROR, peak 3868 MB, 2 beside at start
    - no FAIL line; last lines:
    -   [PASS] [D:lair] same plan same voxel_hash, next seed differs -- e13ef56e3c22 / 1021dfe6863d
    -   [PASS] [X:lair] fast flood agrees with DungeonWalkability._WalkGrid on reached rooms (level 0) -- whole-volume 9713 ms (180385 cells) vs fast 2097 ms (180377 stands)
    -   [PASS] [W:lava_depth] 4 seeds, 10 levels walk clean (styles { "terraced": 9, "compound": 1 }) -- build mean 18027 ms max 23729, walk mean 7413 ms max 11967, 81.3 s wall
    -   [PASS] [O:lava_depth] every pack placed reachable in its room (or the nearest standable one), deterministic -- 96 bodies, 0 spilled to a neighbouring room, 0 trimmed in tight rooms, occupants mean 3411 ms
    -   [PASS] [D:lava_depth] same plan same voxel_hash, next seed differs -- 538620b9385c / 2b3632f99a0c
    -   [PASS] [X:lava_depth] fast flood agrees with DungeonWalkability._WalkGrid on reached rooms (level 0) -- whole-volume 15415 ms (195480 cells) vs fast 2333 ms (165210 stands)

## Green
| suite | commit | verdict | s | peak GB | orphan or leak lines |
|---|---|---|---|---|---|
| test_site_dungeon_plan | a30b3cc97 | pass | 246 | 2.3 | 0 |
| test_room_blueprints | a30b3cc97 | pass | 183 | 2.3 | 0 |
| test_site_dungeon_build -- part2 | a30b3cc97 | pass | 385 | 3.8 | 0 |
| test_site_dungeon_build -- part3 | a30b3cc97 | pass | 539 | 3.7 | 0 |
| test_site_presets | a30b3cc97 | pass | 355 | 3.3 | 0 |
