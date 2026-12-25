# Result 1225_053104_dungeons_gt8 (final, 06:39 UTC, by GT8)
- branch: claude/prod-places@3a3adedd; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | verdict | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|---|
| build_1 | **FAIL** | 1 | 927 | 0 | 0 |
| build_2 | PASS | 0 | 702 | 0 | 0 |
| build_3 | PASS | 0 | 859 | 0 | 0 |
| build_4 | PASS | 0 | 875 | 0 | 0 |
| build_5 | PASS | 0 | 809 | 0 | 0 |
| test_db_site_after | PASS | 0 | 93 | 0 | 0 |
| test_lord_halls | **FAIL** | 1 | 903 | 0 | 0 |
| test_site_presets | PASS | 0 | 434 | 0 | 0 |
| test_wide_bodies | PASS | 0 | 849 | 0 | 0 |

**build_1** (rc=1, 927 s)
```
  [FAIL] [W:geode] 4 seeds, 10 levels walk clean (styles { "hollow_stone": 9, "terraced": 1 }) -- seed 24757 tier 4 L0: ["HEADROOM_LOW:27<32@(381, 40, 541)"]
SUMMARY: 23/24 PASS, 1 FAIL
(tail)
  [PASS] [X:oubliette] fast flood agrees with DungeonWalkability._WalkGrid on reached rooms (level 0) -- whole-volume 11024 ms (205070 cells) vs fast 2323 ms (205067 stands)
  [PASS] [W:spire] 4 seeds, 30 levels walk clean (styles { "stack": 30 }) -- build mean 3026 ms max 8496, walk mean 1819 ms max 5287, 44.7 s wall
  [PASS] [O:spire] every pack placed reachable in its room (or the nearest standable one), deterministic -- 73 bodies, 0 spilled to a neighbouring room, 0 trimmed in tight rooms, occupants mean 841 ms
  [PASS] [D:spire] same plan same voxel_hash, next seed differs -- 96940b652a79 / 05291cf72646
  [PASS] [X:spire] fast flood agrees with DungeonWalkability._WalkGrid on reached rooms (level 0) -- whole-volume 8083 ms (126165 cells) vs fast 1196 ms (126159 stands)
levels built and walked: 80
time 887.7 s
SUMMARY: 23/24 PASS, 1 FAIL
```

**build_2** (rc=0, 702 s)
```
SUMMARY: 24/24 PASS, 0 FAIL
```

**build_3** (rc=0, 859 s)
```
SUMMARY: 24/24 PASS, 0 FAIL
```

**build_4** (rc=0, 875 s)
```
SUMMARY: 20/20 PASS, 0 FAIL
```

**build_5** (rc=0, 809 s)
```
SUMMARY: 20/20 PASS, 0 FAIL
```

**test_db_site_after** (rc=0, 93 s)
```
DB_SITE_AFTER_SUMMARY: passed=36 failed=0 total=36
```

**test_lord_halls** (rc=1, 903 s)
```
  [FAIL] LH1 :: 54 halls, 1 with something lower than the lord needs: blight 2
SUMMARY: 4 passed, 1 failed
(tail)
HALL vault_library 2: 0 of 28664 floor low, least 85 of 68 at (454, 109, 316) (hmoss), rim 98 middle 98, crumbs 0 {  }, drum 0.00
HALL vault_library 5: 0 of 28664 floor low, least 70 of 68 at (211, 94, 511) (hmoss), rim 82 middle 85, crumbs 0 {  }, drum 0.00
  [FAIL] LH1 :: 54 halls, 1 with something lower than the lord needs: blight 2
  [PASS] LH2 :: 12 caverns, 0 no higher in the middle: 
  [PASS] LH3 :: 0 caverns with rock loose in the air: 
  [PASS] LH4 :: 0 caverns with a wall like a drum: 
  [PASS] PLANTED :: a voxel hung in the hall is found in 14 of 14
SUMMARY: 4 passed, 1 failed
```

**test_site_presets** (rc=0, 434 s)
```
SUMMARY: 91/91 PASS, 0 FAIL, 386.7 s
```

**test_wide_bodies** (rc=0, 849 s)
```
SUMMARY: 6 passed, 0 failed
```

**Taken by GT8, 05:32 UTC: test_lord_halls, test_wide_bodies, test_site_presets, test_db_site_after, test_site_dungeon_build.** What is not named here is not mine.
test_site_dungeon_build runs in five parts by --kinds, all kinds.

Against e523e50c: **mended** are the tower's narrow way (test_site_presets 91 of 91), the prospectors' text (test_db_site_after 36 of 36) and, of the headroom, blight and dragon_roost (build_2 whole).

**test_lord_halls LH1 is left with one hall, short by a hair;** the lines asked for, whole:
```
HALL blight 2: 5 of 28664 floor low, least 70 of 72 at (243, 94, 203) (dtimber), rim 79 middle 100, crumbs 0 {  }, drum 0.08
HALL blight 5: 0 of 28664 floor low, least 73 of 72 at (669, 97, 279) (fungus), rim 79 middle 98, crumbs 0 {  }, drum 0.09
```

**test_site_dungeon_build, geode: another spot is low now,** seed 24757 tier 4 level 0 at (381, 40, 541), 27 of 32; the one of e523e50c (seed 16838) is gone.

All five build parts are in: **26 of 27 kinds walk clean,** lair and cave too; the geode's one spot is all that is left of the headroom.

