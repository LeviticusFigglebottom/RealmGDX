# Result 1224_173052_creatures (part, 1 to come, 23:01 UTC, by GT3)
- branch: claude/prod-roost-beast @ 63390e37b; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**test_dungeon_space: 29 of 30 kinds green; siege_tunnel is red, and not by this branch: claude/one 37ceeb02 has the same red row** (six passages in seeds 300 to 314 are 47 high under the ceiling where 48 are asked, WAY_LOW; same places on both, in two runs here). For the dungeons' lane.

test_beast_hunt: not run: green on d7c2d764, nothing that reaches it changed (63390e37 makes blown sand a shade lighter, no more).

test_fauna_life: not run: green on d7c2d764, nothing that reaches it changed (63390e37 makes blown sand a shade lighter, no more).

test_lord_bodies: not run: green on d7c2d764, nothing that reaches it changed (63390e37 makes blown sand a shade lighter, no more).

10 pass, 3 not; SCRIPT ERROR lines 0; leaks at exit: test_biome_fauna

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_barrow_halls | PASS | 514 | 2.7 | 3 |
| test_beast_warns | PASS | 46 | 2.2 | 3 |
| test_biome_fauna | PASS | 153 | 3.0 | 2 |
| test_creatures | PASS | 264 | 0.6 | 3 |
| test_db_kinds | PASS | 67 | 2.2 | 2 |
| test_dungeon_roost | PASS | 144 | 2.9 | 3 |
| test_dungeon_space | **red** | 1421 | 2.8 | 3 |
| test_dungeon_space_siege_tunnel.on_one_37ceeb02 | **red** | 87 | 2.3 | 2 |
| test_dungeon_space_siege_tunnel.run2 | **red** | 92 | 2.5 | 2 |
| test_every_script_loads | PASS | 204 | 2.2 | 3 |
| test_roost_beast | PASS | 99 | 2.9 | 2 |
| test_site_dungeon_plan | PASS | 230 | 2.2 | 3 |
| test_wild_monsters | PASS | 121 | 2.2 | 3 |

test_dungeon_space:
```
  [FAIL] [S:siege_tunnel] 9 levels, 49 fought rooms, all with room -- least clear: main 48, side 36, fight r 70, boss r 102; largest side 1204, build mean 3004 ms { "WAY_LOW": 6 } ["s300:WAY_LOW:L0E00:47<48@(502, 24, 838)", "s307:WAY_LOW:L0E00:47<48@(453, 24, 366)", "s307:WAY_LOW:L2E01:47<48@(705, 24, 130)", "s307:WAY_LOW:L2E03:47<48@(716, 24, 602)", "s307:WAY_LOW:L2E05:47<48@(838, 24, 501)", "s31
SUMMARY: 29/30 PASS, 1 FAIL
```

test_dungeon_space_siege_tunnel.on_one_37ceeb02:
```
  [FAIL] [S:siege_tunnel] 9 levels, 49 fought rooms, all with room -- least clear: main 48, side 36, fight r 68, boss r 102; largest side 1204, build mean 3258 ms { "WAY_LOW": 6 } ["s300:WAY_LOW:L0E00:47<48@(502, 24, 838)", "s307:WAY_LOW:L0E00:47<48@(453, 24, 366)", "s307:WAY_LOW:L2E01:47<48@(705, 24, 130)", "s307:WAY_LOW:L2E03:47<48@(716, 24, 602)", "s307:WAY_LOW:L2E05:47<48@(838, 24, 501)", "s31
SUMMARY: 5/6 PASS, 1 FAIL
```

test_dungeon_space_siege_tunnel.run2:
```
  [FAIL] [S:siege_tunnel] 9 levels, 49 fought rooms, all with room -- least clear: main 48, side 36, fight r 70, boss r 102; largest side 1204, build mean 3612 ms { "WAY_LOW": 6 } ["s300:WAY_LOW:L0E00:47<48@(502, 24, 838)", "s307:WAY_LOW:L0E00:47<48@(453, 24, 366)", "s307:WAY_LOW:L2E01:47<48@(705, 24, 130)", "s307:WAY_LOW:L2E03:47<48@(716, 24, 602)", "s307:WAY_LOW:L2E05:47<48@(838, 24, 501)", "s31
SUMMARY: 5/6 PASS, 1 FAIL
```
