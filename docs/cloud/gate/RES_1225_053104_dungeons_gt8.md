# Result 1225_053104_dungeons_gt8 (part, 1 to come, 06:16 UTC, by GT8)
- branch: claude/prod-places@3a3adedd; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | verdict | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|---|
| build_1 | **FAIL** | 1 | 927 | 0 | 0 |
| build_2 | PASS | 0 | 702 | 0 | 0 |
| build_3 | PASS | 0 | 859 | 0 | 0 |
| build_4 | no verdict (killed) | 137 | 748 | 0 | 0 |
| build_5 | no verdict (killed) | 137 | 408 | 0 | 0 |
| test_db_site_after | PASS | 0 | 93 | 0 | 0 |
| test_lord_halls | **FAIL** | 1 | 903 | 0 | 0 |
| test_site_presets | PASS | 0 | 434 | 0 | 0 |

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

**build_4** (rc=137, 748 s)
```
(tail)
  [PASS] [O:flooded_depth] every pack placed reachable in its room (or the nearest standable one), deterministic -- 113 bodies, 0 spilled to a neighbouring room, 0 trimmed in tight rooms, occupants mean 2836 ms
  [PASS] [D:flooded_depth] same plan same voxel_hash, next seed differs -- 0006294c7e19 / 7efdc3332890
  [PASS] [X:flooded_depth] fast flood agrees with DungeonWalkability._WalkGrid on reached rooms (level 0) -- whole-volume 32968 ms (191430 cells) vs fast 4693 ms (191430 stands)
  [PASS] [W:ice_cavern] 4 seeds, 10 levels walk clean (styles { "den": 1, "terraced": 7, "organic": 2 }) -- build mean 32507 ms max 38779, walk mean 4996 ms max 8018, 115.0 s wall
  [PASS] [O:ice_cavern] every pack placed reachable in its room (or the nearest standable one), deterministic -- 112 bodies, 0 spilled to a neighbouring room, 0 trimmed in tight rooms, occupants mean 2145 ms
  [PASS] [D:ice_cavern] same plan same voxel_hash, next seed differs -- f7c953a0ebf8 / 9deb34c784fd
  [PASS] [X:ice_cavern] fast flood agrees with DungeonWalkability._WalkGrid on reached rooms (level 0) -- whole-volume 20393 ms (144111 cells) vs fast 5223 ms (144098 stands)
/home/user/gt8/g.sh: line 8: 18980 Killed                  timeout -k 10 $to /home/user/.cache/realmgdx-cloud/godot/godot --headless $EXTRA --path game --script res://$p "$@"
```

**build_5** (rc=137, 408 s)
```
(tail)
  [PASS] [W:delve_hold] 4 seeds, 10 levels walk clean (styles { "great_halls": 9, "organic": 1 }) -- build mean 11103 ms max 35556, walk mean 6046 ms max 7866, 74.9 s wall
  [PASS] [O:delve_hold] every pack placed reachable in its room (or the nearest standable one), deterministic -- 109 bodies, 0 spilled to a neighbouring room, 0 trimmed in tight rooms, occupants mean 3807 ms
  [PASS] [D:delve_hold] same plan same voxel_hash, next seed differs -- bf9f09a5f4de / 7db1d304bfd7
  [PASS] [X:delve_hold] fast flood agrees with DungeonWalkability._WalkGrid on reached rooms (level 0) -- whole-volume 9405 ms (252388 cells) vs fast 3061 ms (252388 stands)
  [PASS] [W:fey_hollow] 4 seeds, 10 levels walk clean (styles { "organic": 9, "terraced": 1 }) -- build mean 24016 ms max 35343, walk mean 4464 ms max 7170, 93.6 s wall
  [PASS] [O:fey_hollow] every pack placed reachable in its room (or the nearest standable one), deterministic -- 121 bodies, 0 spilled to a neighbouring room, 0 trimmed in tight rooms, occupants mean 2293 ms
  [PASS] [D:fey_hollow] same plan same voxel_hash, next seed differs -- fec2d1b394cf / 07360b30a164
/home/user/gt8/g.sh: line 8:   495 Killed                  timeout -k 10 $to /home/user/.cache/realmgdx-cloud/godot/godot --headless $EXTRA --path game --script res://$p "$@"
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

**Taken by GT8, 05:32 UTC: test_lord_halls, test_wide_bodies, test_site_presets, test_db_site_after, test_site_dungeon_build.** What is not named here is not mine.
test_site_dungeon_build runs in five parts by --kinds, all kinds.

