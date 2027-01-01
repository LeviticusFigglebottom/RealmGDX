# Result 1231_175012_db-halls-p4_gt4 (FINAL)
- branch: claude/cloud-db-p4; run on c5925e6c; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 31 Dec)
- 15 pass, 0 not green; SCRIPT ERROR 0

test_site_dungeon_build: the first run was killed for memory after 35 minutes (a game of GT4's own beside it, not the suite). By then **15 of the 28 kinds were done, all 60 rows green, none red**: barrow, beast_nest, blight, catacomb, cave, crypt, cult_shrine, delve_hold, dragon_roost, fey_hollow, flooded_depth, geode, haunted_manor, ice_cavern, insect_hive. The other 13 run one kind at a time (--kinds).

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_lord_bodies | - | PASS | 209 | 3.4 | 0 | - | c5925e6c |
| test_lord_roofs | - | PASS | 546 | 5.4 | 0 | - | c5925e6c |
| test_site_dungeon_build, ziggurat | --kinds ziggurat | PASS | 175 | 4.2 | 0 | - | c5925e6c |
| test_site_dungeon_build, mine | --kinds mine | PASS | 118 | 4.4 | 0 | - | c5925e6c |
| test_site_dungeon_build, ruin_hideout | --kinds ruin_hideout | PASS | 127 | 4.3 | 0 | - | c5925e6c |
| test_site_dungeon_build, sunken_temple | --kinds sunken_temple | PASS | 140 | 4.5 | 0 | - | c5925e6c |
| test_site_dungeon_build, spire | --kinds spire | PASS | 123 | 4.0 | 0 | - | c5925e6c |
| test_site_dungeon_build, sewer | --kinds sewer | PASS | 110 | 4.2 | 0 | - | c5925e6c |
| test_site_dungeon_build, warren | --kinds warren | PASS | 147 | 4.4 | 0 | - | c5925e6c |
| test_site_dungeon_build, lava_depth | --kinds lava_depth | PASS | 163 | 4.3 | 0 | - | c5925e6c |
| test_site_dungeon_build, lair | --kinds lair | PASS | 142 | 4.0 | 0 | - | c5925e6c |
| test_site_dungeon_build, oubliette | --kinds oubliette | PASS | 104 | 4.0 | 0 | - | c5925e6c |
| test_site_dungeon_build, smugglers_cove | --kinds smugglers_cove | PASS | 150 | 4.8 | 0 | - | c5925e6c |
| test_site_dungeon_build, siege_tunnel | --kinds siege_tunnel | PASS | 104 | 4.5 | 0 | - | c5925e6c |
| test_site_dungeon_build, vault_library | --kinds vault_library | PASS | 111 | 4.3 | 0 | - | c5925e6c |

test_site_dungeon_build, ziggurat, the lines asked for:
```
  [PASS] [W:ziggurat] 4 seeds, 10 levels walk clean (styles { "stepped_mount": 10 }) -- build mean 9534 ms max 11312, walk mean 8268 ms max 10860, 68.8 s wall
  [PASS] [O:ziggurat] every pack placed reachable in its room (or the nearest standable one), deterministic -- 143 bodies, 0 spilled to a neighbouring room, 0 trimmed in tight rooms, occupants mean 6248 ms
  [PASS] [D:ziggurat] same plan same voxel_hash, next seed differs -- 66edbbbd8f87 / 72510e70c1fa
  [PASS] [X:ziggurat] fast flood agrees with DungeonWalkability._WalkGrid on reached rooms (level 0) -- whole-volume 20363 ms (229742 cells) vs fast 4750 ms (229742 stands)
```

test_site_dungeon_build, mine, the lines asked for:
```
  [PASS] [W:mine] 4 seeds, 10 levels walk clean (styles { "drift": 9, "organic": 1 }) -- build mean 7626 ms max 14592, walk mean 5254 ms max 8607, 43.5 s wall
  [PASS] [O:mine] every pack placed reachable in its room (or the nearest standable one), deterministic -- 115 bodies, 0 spilled to a neighbouring room, 0 trimmed in tight rooms, occupants mean 2542 ms
  [PASS] [D:mine] same plan same voxel_hash, next seed differs -- 1dca0f27a52b / bfd1015280c2
  [PASS] [X:mine] fast flood agrees with DungeonWalkability._WalkGrid on reached rooms (level 0) -- whole-volume 12155 ms (168314 cells) vs fast 1929 ms (168314 stands)
```

test_site_dungeon_build, ruin_hideout, the lines asked for:
```
  [PASS] [W:ruin_hideout] 4 seeds, 10 levels walk clean (styles { "compound": 9, "organic": 1 }) -- build mean 6177 ms max 8684, walk mean 6436 ms max 9343, 43.3 s wall
  [PASS] [O:ruin_hideout] every pack placed reachable in its room (or the nearest standable one), deterministic -- 107 bodies, 0 spilled to a neighbouring room, 0 trimmed in tight rooms, occupants mean 3450 ms
  [PASS] [D:ruin_hideout] same plan same voxel_hash, next seed differs -- 0107018785dd / 5e49deb7dfe2
  [PASS] [X:ruin_hideout] fast flood agrees with DungeonWalkability._WalkGrid on reached rooms (level 0) -- whole-volume 15540 ms (374677 cells) vs fast 4056 ms (374665 stands)
```

test_site_dungeon_build, sunken_temple, the lines asked for:
```
  [PASS] [W:sunken_temple] 4 seeds, 10 levels walk clean (styles { "concentric": 10 }) -- build mean 11685 ms max 16672, walk mean 5840 ms max 10952, 55.4 s wall
  [PASS] [O:sunken_temple] every pack placed reachable in its room (or the nearest standable one), deterministic -- 126 bodies, 0 spilled to a neighbouring room, 0 trimmed in tight rooms, occupants mean 3338 ms
  [PASS] [D:sunken_temple] same plan same voxel_hash, next seed differs -- d8a9e0a6c462 / b2c100d44a85
  [PASS] [X:sunken_temple] fast flood agrees with DungeonWalkability._WalkGrid on reached rooms (level 0) -- whole-volume 12159 ms (144303 cells) vs fast 2881 ms (144300 stands)
```

test_site_dungeon_build, spire, the lines asked for:
```
  [PASS] [W:spire] 4 seeds, 30 levels walk clean (styles { "stack": 30 }) -- build mean 3861 ms max 10812, walk mean 2065 ms max 5656, 54.2 s wall
  [PASS] [O:spire] every pack placed reachable in its room (or the nearest standable one), deterministic -- 72 bodies, 0 spilled to a neighbouring room, 0 trimmed in tight rooms, occupants mean 993 ms
  [PASS] [D:spire] same plan same voxel_hash, next seed differs -- 32e80cfdcc42 / 708dfa93ccfc
  [PASS] [X:spire] fast flood agrees with DungeonWalkability._WalkGrid on reached rooms (level 0) -- whole-volume 6830 ms (126165 cells) vs fast 1309 ms (126159 stands)
```

test_site_dungeon_build, sewer, the lines asked for:
```
  [PASS] [W:sewer] 4 seeds, 10 levels walk clean (styles { "channel_grid": 8, "drift": 1, "compound": 1 }) -- build mean 6621 ms max 10452, walk mean 4963 ms max 8528, 40.4 s wall
  [PASS] [O:sewer] every pack placed reachable in its room (or the nearest standable one), deterministic -- 111 bodies, 0 spilled to a neighbouring room, 0 trimmed in tight rooms, occupants mean 2267 ms
  [PASS] [D:sewer] same plan same voxel_hash, next seed differs -- 62ba1f555d06 / 33a6cfe9cbbb
  [PASS] [X:sewer] fast flood agrees with DungeonWalkability._WalkGrid on reached rooms (level 0) -- whole-volume 9512 ms (154275 cells) vs fast 1871 ms (154266 stands)
```

test_site_dungeon_build, warren, the lines asked for:
```
  [PASS] [W:warren] 4 seeds, 10 levels walk clean (styles { "burrow": 8, "drift": 2 }) -- build mean 8870 ms max 15011, walk mean 3921 ms max 5996, 44.5 s wall
  [PASS] [O:warren] every pack placed reachable in its room (or the nearest standable one), deterministic -- 133 bodies, 0 spilled to a neighbouring room, 0 trimmed in tight rooms, occupants mean 2119 ms
  [PASS] [D:warren] same plan same voxel_hash, next seed differs -- e0de09945f32 / 8bb56ca2f260
  [PASS] [X:warren] fast flood agrees with DungeonWalkability._WalkGrid on reached rooms (level 0) -- whole-volume 17081 ms (207524 cells) vs fast 2802 ms (207512 stands)
```

test_site_dungeon_build, lava_depth, the lines asked for:
```
  [PASS] [W:lava_depth] 4 seeds, 10 levels walk clean (styles { "terraced": 9, "compound": 1 }) -- build mean 12156 ms max 17252, walk mean 4666 ms max 6112, 52.7 s wall
  [PASS] [O:lava_depth] every pack placed reachable in its room (or the nearest standable one), deterministic -- 95 bodies, 0 spilled to a neighbouring room, 0 trimmed in tight rooms, occupants mean 2076 ms
  [PASS] [D:lava_depth] same plan same voxel_hash, next seed differs -- 214f91d5bb8d / 67de522376e7
  [PASS] [X:lava_depth] fast flood agrees with DungeonWalkability._WalkGrid on reached rooms (level 0) -- whole-volume 15464 ms (207532 cells) vs fast 2741 ms (194092 stands)
```

test_site_dungeon_build, lair, the lines asked for:
```
  [PASS] [W:lair] 4 seeds, 10 levels walk clean (styles { "den": 9, "drift": 1 }) -- build mean 10436 ms max 14131, walk mean 3659 ms max 4574, 47.2 s wall
  [PASS] [O:lair] every pack placed reachable in its room (or the nearest standable one), deterministic -- 87 bodies, 0 spilled to a neighbouring room, 0 trimmed in tight rooms, occupants mean 1660 ms
  [PASS] [D:lair] same plan same voxel_hash, next seed differs -- 58cce143f506 / 1bd42e50dfa5
  [PASS] [X:lair] fast flood agrees with DungeonWalkability._WalkGrid on reached rooms (level 0) -- whole-volume 9419 ms (183999 cells) vs fast 2411 ms (183992 stands)
```

test_site_dungeon_build, oubliette, the lines asked for:
```
  [PASS] [W:oubliette] 4 seeds, 10 levels walk clean (styles { "den": 1, "lattice": 8, "compound": 1 }) -- build mean 4974 ms max 6385, walk mean 3364 ms max 7098, 29.0 s wall
  [PASS] [O:oubliette] every pack placed reachable in its room (or the nearest standable one), deterministic -- 93 bodies, 0 spilled to a neighbouring room, 0 trimmed in tight rooms, occupants mean 1631 ms
  [PASS] [D:oubliette] same plan same voxel_hash, next seed differs -- 2fd82e102b72 / f78bcc0269a8
  [PASS] [X:oubliette] fast flood agrees with DungeonWalkability._WalkGrid on reached rooms (level 0) -- whole-volume 9178 ms (205070 cells) vs fast 2185 ms (205067 stands)
```

test_site_dungeon_build, smugglers_cove, the lines asked for:
```
  [PASS] [W:smugglers_cove] 4 seeds, 10 levels walk clean (styles { "terraced": 9, "compound": 1 }) -- build mean 11940 ms max 19014, walk mean 4185 ms max 5306, 52.9 s wall
  [PASS] [O:smugglers_cove] every pack placed reachable in its room (or the nearest standable one), deterministic -- 93 bodies, 0 spilled to a neighbouring room, 0 trimmed in tight rooms, occupants mean 1842 ms
  [PASS] [D:smugglers_cove] same plan same voxel_hash, next seed differs -- 7c7da6cfcbbe / 0e55963be5fe
  [PASS] [X:smugglers_cove] fast flood agrees with DungeonWalkability._WalkGrid on reached rooms (level 0) -- whole-volume 15440 ms (209099 cells) vs fast 2878 ms (209090 stands)
```

test_site_dungeon_build, siege_tunnel, the lines asked for:
```
  [PASS] [W:siege_tunnel] 4 seeds, 10 levels walk clean (styles { "drift": 10 }) -- build mean 5115 ms max 5930, walk mean 4086 ms max 6256, 32.6 s wall
  [PASS] [O:siege_tunnel] every pack placed reachable in its room (or the nearest standable one), deterministic -- 117 bodies, 0 spilled to a neighbouring room, 0 trimmed in tight rooms, occupants mean 2523 ms
  [PASS] [D:siege_tunnel] same plan same voxel_hash, next seed differs -- 9e4854c73d44 / bd82fe49329f
  [PASS] [X:siege_tunnel] fast flood agrees with DungeonWalkability._WalkGrid on reached rooms (level 0) -- whole-volume 14533 ms (219118 cells) vs fast 2428 ms (219116 stands)
```

test_site_dungeon_build, vault_library, the lines asked for:
```
  [PASS] [W:vault_library] 4 seeds, 10 levels walk clean (styles { "lattice": 9, "drift": 1 }) -- build mean 7170 ms max 9465, walk mean 3953 ms max 5511, 37.8 s wall
  [PASS] [O:vault_library] every pack placed reachable in its room (or the nearest standable one), deterministic -- 136 bodies, 0 spilled to a neighbouring room, 0 trimmed in tight rooms, occupants mean 2444 ms
  [PASS] [D:vault_library] same plan same voxel_hash, next seed differs -- 53ef21cfe9cb / 1317439079d7
  [PASS] [X:vault_library] fast flood agrees with DungeonWalkability._WalkGrid on reached rooms (level 0) -- whole-volume 9096 ms (218068 cells) vs fast 2388 ms (218065 stands)
```
