# Result 1223_071447_dungeons (final, 11:43 UTC, by GT8)
- branch: claude/prod-moments-one@92923f95; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|
| build_rest | 0 | 974 | 0 | 0 |
| entrance_rest_a | 0 | 1002 | 0 | 0 |
| entrance_rest_b | 0 | 1274 | 0 | 0 |
| moments_sewer | 0 | 226 | 0 | 0 |
| play_2seeds_a | 0 | 392 | 0 | 0 |
| play_2seeds_b | 0 | 465 | 0 | 0 |
| test_db_bots | 0 | 766 | 0 | 0 |
| test_shipped_cache | 0 | 41 | 0 | 0 |
| test_site_dungeon_build | 124 | 1501 | 0 | 0 |
| test_site_dungeon_entrance | 124 | 1501 | 0 | 0 |
| test_site_dungeon_plan | 0 | 275 | 0 | 0 |
| test_site_dungeon_play | 124 | 1500 | 0 | 0 |
| test_site_dungeon_story | 0 | 111 | 0 | 0 |
| test_valley_site_dungeon_mount | 0 | 262 | 0 | 3 |

**build_rest** (rc=0, 974 s)
```
SUMMARY: 44/44 PASS, 0 FAIL
```

**entrance_rest_a** (rc=0, 1002 s)
```
SUMMARY: 9 passed, 0 failed (93198 ms)
SUMMARY: 9 passed, 0 failed (75037 ms)
SUMMARY: 9 passed, 0 failed (139802 ms)
SUMMARY: 9 passed, 0 failed (75780 ms)
SUMMARY: 9 passed, 0 failed (112213 ms)
SUMMARY: 9 passed, 0 failed (105392 ms)
SUMMARY: 9 passed, 0 failed (134727 ms)
```

**entrance_rest_b** (rc=0, 1274 s)
```
SUMMARY: 9 passed, 0 failed (89776 ms)
SUMMARY: 9 passed, 0 failed (142879 ms)
SUMMARY: 9 passed, 0 failed (87556 ms)
SUMMARY: 9 passed, 0 failed (208326 ms)
SUMMARY: 9 passed, 0 failed (431499 ms)
SUMMARY: 9 passed, 0 failed (99909 ms)
```

**moments_sewer** (rc=0, 226 s)
```
SUMMARY test_site_moments: 4 passed, 0 failed
```

**play_2seeds_a** (rc=0, 392 s)
```
SUMMARY: 12/12 PASS, 0 FAIL
```

**play_2seeds_b** (rc=0, 465 s)
```
SUMMARY: 13/13 PASS, 0 FAIL
```

**test_db_bots** (rc=0, 766 s)
```
SUMMARY: 21/21 PASS, 0 FAIL (731333 ms)
```

**test_shipped_cache** (rc=0, 41 s)
```
PROD_PERF_SHIPPED_CACHE_SUMMARY: passed=6 failed=0 total=6
```

**test_site_dungeon_build** (rc=124, 1501 s)
```
(tail)
  [PASS] [W:insect_hive] 4 seeds, 10 levels walk clean (styles { "burrow": 9, "terraced": 1 }) -- build mean 8656 ms max 16517, walk mean 3639 ms max 6352, 38.5 s wall
  [PASS] [O:insect_hive] every pack placed reachable in its room (or the nearest standable one), deterministic -- 125 bodies, 0 spilled to a neighbouring room, 0 trimmed in tight rooms, occupants mean 1960 ms
  [PASS] [D:insect_hive] same plan same voxel_hash, next seed differs -- cad5ae81a464 / 19cf3176ca4b
  [PASS] [X:insect_hive] fast flood agrees with DungeonWalkability._WalkGrid on reached rooms (level 0) -- whole-volume 11292 ms (121859 cells) vs fast 1325 ms (121859 stands)
  [PASS] [W:lair] 4 seeds, 10 levels walk clean (styles { "den": 9, "drift": 1 }) -- build mean 10704 ms max 14892, walk mean 3475 ms max 5210, 47.7 s wall
  [PASS] [O:lair] every pack placed reachable in its room (or the nearest standable one), deterministic -- 82 bodies, 0 spilled to a neighbouring room, 0 trimmed in tight rooms, occupants mean 1573 ms
  [PASS] [D:lair] same plan same voxel_hash, next seed differs -- e13ef56e3c22 / 1021dfe6863d
  [PASS] [X:lair] fast flood agrees with DungeonWalkability._WalkGrid on reached rooms (level 0) -- whole-volume 12809 ms (180385 cells) vs fast 2226 ms (180377 stands)
```

**test_site_dungeon_entrance** (rc=124, 1501 s)
```
(tail)
  [PASS] [V:manor_steps] every seed/tier/family gives different voxels -- 240 distinct / 240
  [PASS] [D:manor_steps] same plan, same voxels -- 8679a844273f2e62
  [PASS] [W:manor_steps] 24 walks: capsule from the front edge to door_pos; centreline >= 20 x 40, rise <= 4, going >= 6
  [PASS] [B:mausoleum_door] 240 builds (4 families x tiers 1/3/5 x 20 seeds), door and trigger inside
  [PASS] [U:mausoleum_door] inside budget -- max 6821892 cells, 2213749 solid, 10.1 m wide; build mean 465 ms max 911 ms
  [PASS] [V:mausoleum_door] every seed/tier/family gives different voxels -- 240 distinct / 240
  [PASS] [D:mausoleum_door] same plan, same voxels -- 06acdb11c6a3931a
  [PASS] [W:mausoleum_door] 24 walks: capsule from the front edge to door_pos; centreline >= 20 x 40, rise <= 4, going >= 6
```

**test_site_dungeon_plan** (rc=0, 275 s)
```
SUMMARY: 109/109 PASS, 0 FAIL
```

**test_site_dungeon_play** (rc=124, 1500 s)
```
(tail)
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org

=== SITE DUNGEON PLAYTHROUGH (seeds per kind: 8) ===
  [PASS] [P:barrow] 8 plans solved in the voxels without secrets, every lock real, every room with secrets -- 17 locks opened (17 with their far room checked shut off until then), at most 11 rounds, 420.1 s
  [PASS] [P:beast_nest] 8 plans solved in the voxels without secrets, every lock real, every room with secrets -- 20 locks opened (20 with their far room checked shut off until then), at most 9 rounds, 234.4 s
  [PASS] [P:catacomb] 8 plans solved in the voxels without secrets, every lock real, every room with secrets -- 22 locks opened (22 with their far room checked shut off until then), at most 11 rounds, 318.2 s
  [PASS] [P:cave] 8 plans solved in the voxels without secrets, every lock real, every room with secrets -- 20 locks opened (20 with their far room checked shut off until then), at most 10 rounds, 407.1 s
```

**test_site_dungeon_story** (rc=0, 111 s)
```
SUMMARY: 112/112 PASS, 0 FAIL
```

**test_valley_site_dungeon_mount** (rc=0, 262 s)
```
SUMMARY: 21/21 PASS, 0 FAIL
```

`test_site_dungeon_play` with its default of 8 seeds needs about 6 minutes a kind here, near two hours in all: cut at 1500 s, not hung and not failed; the four kinds it came to are green. The other kinds run with `--seeds 2` (play_2seeds_a, _b). It was put in by GT8 for a suite that does not exist, not asked for by name.
`test_site_dungeon_build` was likewise cut at 1500 s, every line green up to and with lair; the kinds after it run as build_rest with the default seeds.
`test_site_dungeon_entrance` too was cut at 1500 s with every line green; the entrances it did not come to run one by one as entrance_rest_a and _b.

## Earlier session (07:35 UTC, 8 parts and the lints)
- branch: claude/prod-moments-one @ 92923f95; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **8 exit 0, 0 not 0, 9 to come**

`test_site_dungeon_save.gd` and `test_site_dungeons.gd` do not exist on this commit, nor on claude/pc-one-trial or claude/prod-moments (only `site/site_dungeon_save.gd`, which is no test). In their place run here: test_site_dungeon_play, _plan, _build, _entrance, _story. Please name the ones meant if others were.

| lint | verdict |
|---|---|
| op_lint | **FAIL**: `MORE world/dungeons/blueprint/site_live.gd::points: 1, was 0`, at site_live.gd:57 `==` ; **not on the base**: green on claude/pc-one-trial b6d58511c (0 open operators). site_live.gd is the same on both. The branch adds a caller, site_moments.gd:200 `SiteLive.points(plan, level)`, so the likely cause is that worker code now reaches `points`, whose `c.get("pos") == null` compares a Variant |
| lambda_lint | pass |
| theme_lint check | pass (0 T01, 0 T02; 13048 = baseline) |
| public_lint | pass (0 findings) |

| suite | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|
| world/dungeons/tests/test_site_moments.gd -- --only=mine | 0 | 263 | 0 | 0 |
| world/dungeons/tests/test_site_moments.gd -- --only=catacomb | 0 | 209 | 0 | 0 |
| world/dungeons/tests/test_site_moments.gd -- --only=barrow | 0 | 277 | 0 | 0 |
| world/dungeons/tests/test_site_moments.gd -- --only=smugglers_cove | 0 | 300 | 0 | 0 |
| world/dungeons/tests/test_site_moments.gd -- --only=crypt | 0 | 275 | 0 | 0 |
| world/dungeons/tests/test_site_moments.gd -- --only=ruin_hideout | 0 | 216 | 0 | 0 |
| world/dungeons/tests/test_site_moments.gd -- --only=warren | 0 | 249 | 0 | 0 |
| world/dungeons/tests/test_site_moments.gd -- --only=beast_nest | 0 | 243 | 0 | 0 |

**world/dungeons/tests/test_site_moments.gd -- --only=mine** (rc=0, 263s)
```
SUMMARY test_site_moments: 10 passed, 0 failed
```

**world/dungeons/tests/test_site_moments.gd -- --only=catacomb** (rc=0, 209s)
```
SUMMARY test_site_moments: 4 passed, 0 failed
```

**world/dungeons/tests/test_site_moments.gd -- --only=barrow** (rc=0, 277s)
```
SUMMARY test_site_moments: 5 passed, 0 failed
```

**world/dungeons/tests/test_site_moments.gd -- --only=smugglers_cove** (rc=0, 300s)
```
SUMMARY test_site_moments: 4 passed, 0 failed
```

**world/dungeons/tests/test_site_moments.gd -- --only=crypt** (rc=0, 275s)
```
SUMMARY test_site_moments: 4 passed, 0 failed
```

**world/dungeons/tests/test_site_moments.gd -- --only=ruin_hideout** (rc=0, 216s)
```
SUMMARY test_site_moments: 4 passed, 0 failed
```

**world/dungeons/tests/test_site_moments.gd -- --only=warren** (rc=0, 249s)
```
SUMMARY test_site_moments: 4 passed, 0 failed
```

**world/dungeons/tests/test_site_moments.gd -- --only=beast_nest** (rc=0, 243s)
```
SUMMARY test_site_moments: 4 passed, 0 failed
```
