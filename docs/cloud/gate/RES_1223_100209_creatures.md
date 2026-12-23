# Result 1223_100209_creatures (final, 16:09 UTC, by GT3)
- branch: claude/prod-lord-probe @ 09573912b; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**test_dungeon_roost: RO2, seed 1, the fight room L2R03 is a little short of floor (205, wanted 208); it was 207 in this lane's 1223_054502.** Everything else in it passes. The run on the lane's own parent 9066083b follows (343418ac, the integration parent, does not have the test).

**test_creatures 1177 of 1179:** MIRROR (war_dog: middle parts 1.16 voxels off centre) and BAKED (jaguar, tapir, tapir_young, war_dog are staler than their data: tools/creatures/bake_creatures.gd).

On the lane's own parent 9066083b test_dungeon_roost has the same red: FIGHT_ROOM_TIGHT:L2R03:167<208. It is the lane's, not the join's.

A second run gives the same two red rows of test_creatures.

**test_dungeon_space 29 of 30: in the siege tunnel six main ways are one voxel too low (47 high, wanted 48)**, seeds 300, 307 (four times) and 314; with --why each names `dtimber`, the pit props' timber, as what hangs in the way. The same six in a second run; every other kind has its room. **On the lane's own parent 9066083b the kind is green (least clear 52), so it came with the join**. The other parent, 343418ac, has the same six: it came from that side (the weapons branches prod-weapons-table, -both-views, -view-guard and -warden hold that commit too), not from this lane's work.

3 pass, 7 not; SCRIPT ERROR lines 0; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_creatures | **red** | 186 | 0.4 | 3 |
| test_creatures.run2 | **red** | 141 | 0.4 | 3 |
| test_dungeon_roost | **red** | 36 | 1.0 | 3 |
| test_dungeon_roost.on_parent_9066083bb | **red** | 35 | 0.9 | 3 |
| test_dungeon_space | **red** | 1278 | 0.8 | 3 |
| test_dungeon_space_siege_tunnel.on_parent_343418ac | **red** | 34 | 0.6 | 3 |
| test_dungeon_space_siege_tunnel.on_parent_9066083bb | PASS | 58 | 0.7 | 3 |
| test_dungeon_space_siege_tunnel.run2 | **red** | 30 | 0.5 | 3 |
| test_lord_bodies | PASS | 6 | 0.5 | 3 |
| test_roost_beast | PASS | 97 | 2.6 | 3 |

test_creatures:
```
  [FAIL] MIRROR :: war_dog: left and right are one shape reflected - 34 pairs, worst vertex 0.00000, joint 0.00000, middle parts off centre 1.1584 voxels
  [FAIL] BAKED :: every creature is baked from its present data - 161 baked, stale ["jaguar", "tapir", "tapir_young", "war_dog"] (run tools/creatures/bake_creatures.gd)
```

test_creatures.run2:
```
  [FAIL] MIRROR :: war_dog: left and right are one shape reflected - 34 pairs, worst vertex 0.00000, joint 0.00000, middle parts off centre 1.1584 voxels
  [FAIL] BAKED :: every creature is baked from its present data - 161 baked, stale ["jaguar", "tapir", "tapir_young", "war_dog"] (run tools/creatures/bake_creatures.gd)
```

test_dungeon_roost:
```
  [FAIL] [RO2] seed 1: clear 25.6 m across, built in 3457 ms, walk [] space ["FIGHT_ROOM_TIGHT:L2R03:205<208"]
SUMMARY: 17/18 PASS, 1 FAIL
```

test_dungeon_roost.on_parent_9066083bb:
```
  [FAIL] [RO2] seed 1: clear 25.8 m across, built in 3943 ms, walk [] space ["FIGHT_ROOM_TIGHT:L2R03:206<208"]
SUMMARY: 17/18 PASS, 1 FAIL
```

test_dungeon_space:
```
  [FAIL] [S:siege_tunnel] 9 levels, 49 fought rooms, all with room -- least clear: main 48, side 36, fight r 70, boss r 102; largest side 1204, build mean 2494 ms { "WAY_LOW": 6 } ["s300:WAY_LOW:L0E00:47<48@(502, 24, 838)", "s307:WAY_LOW:L0E00:47<48@(453, 24, 366)", "s307:WAY_LOW:L2E01:47<48@(705, 24, 130)", "s307:WAY_LOW:L2E03:47<48@(716, 24, 602)", "s307:WAY_LOW:L2E05:47<48@(838, 24, 501)", "s31
SUMMARY: 29/30 PASS, 1 FAIL
```

test_dungeon_space_siege_tunnel.on_parent_343418ac:
```
  [FAIL] [S:siege_tunnel] 9 levels, 49 fought rooms, all with room -- least clear: main 48, side 36, fight r 68, boss r 102; largest side 1204, build mean 2739 ms { "WAY_LOW": 6 } ["s300:WAY_LOW:L0E00:47<48@(502, 24, 838)", "s307:WAY_LOW:L0E00:47<48@(453, 24, 366)", "s307:WAY_LOW:L2E01:47<48@(705, 24, 130)", "s307:WAY_LOW:L2E03:47<48@(716, 24, 602)", "s307:WAY_LOW:L2E05:47<48@(838, 24, 501)", "s31
SUMMARY: 5/6 PASS, 1 FAIL
```

test_dungeon_space_siege_tunnel.run2:
```
  [FAIL] [S:siege_tunnel] 9 levels, 49 fought rooms, all with room -- least clear: main 48, side 36, fight r 70, boss r 102; largest side 1204, build mean 2303 ms { "WAY_LOW": 6 } ["s300:WAY_LOW:L0E00:47<48@(502, 24, 838)", "s307:WAY_LOW:L0E00:47<48@(453, 24, 366)", "s307:WAY_LOW:L2E01:47<48@(705, 24, 130)", "s307:WAY_LOW:L2E03:47<48@(716, 24, 602)", "s307:WAY_LOW:L2E05:47<48@(838, 24, 501)", "s31
SUMMARY: 5/6 PASS, 1 FAIL
```
