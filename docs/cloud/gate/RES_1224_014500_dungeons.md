# Result 1224_014500_dungeons (final, 02:09 UTC, by GT8)
- branch: claude/prod-lord-probe2@ea15457d; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|
| op_lint | 0 | 94 | 0 | 0 |
| test_dungeon_roost | 1 | 58 | 0 | 0 |
| test_lord_halls | 1 | 449 | 0 | 0 |
| test_lord_roofs | 1 | 325 | 0 | 0 |
| test_roost_beast | 0 | 69 | 0 | 0 |
| test_site_dungeon_plan | 0 | 549 | 0 | 0 |

**op_lint** (rc=0, 94 s)
```
78 passed in 19.33s
```

**test_dungeon_roost** (rc=1, 58 s)
```
  [FAIL] [RO2] seed 0: clear 24.2 m across, built in 4035 ms, walk [] space ["FIGHT_ROOM_TIGHT:L2R03:194<208"]
SUMMARY: 19/20 PASS, 1 FAIL
(tail)
  [PASS] [RO2] seed 2: clear 27.5 m across, built in 3698 ms, walk [] space []
  [PASS] [RO3] seed 2: 19.6 m of air to the sky; the ledge 6.2 m up with 6.1 m over it
  [PASS] [RO4] seed 2: boulders [2.75, 3.0, 2.5] m high, 1604 of the hoard's columns gold
  [PASS] [RO1] seed 3 tier 6: ["den", "den", "roost"] []
  [PASS] [RO2] seed 3: clear 26.8 m across, built in 3617 ms, walk [] space []
  [PASS] [RO3] seed 3: 19.6 m of air to the sky; the ledge 6.2 m up with 6.1 m over it
  [PASS] [RO4] seed 3: boulders [2.75, 2.5, 2.25] m high, 1595 of the hoard's columns gold
SUMMARY: 19/20 PASS, 1 FAIL
```

**test_lord_halls** (rc=1, 449 s)
```
HALL barrow 2: 0 of 28664 floor low, least 86 of 66 at (513, 110, 300) (hmoss), rim 98 middle 104, crumbs 0 {  }
HALL barrow 5: 0 of 28664 floor low, least 89 of 66 at (677, 113, 322) (hmoss), rim 99 middle 102, crumbs 0 {  }
HALL catacomb 2: 0 of 28664 floor low, least 82 of 72 at (629, 106, 154) (hmoss), rim 88 middle 88, crumbs 0 {  }
HALL catacomb 5: 0 of 28664 floor low, least 90 of 72 at (959, 114, 145) (hmoss), rim 96 middle 96, crumbs 0 {  }
HALL cave 2: 0 of 28664 floor low, least 79 of 72 at (477, 103, 391) (drock), rim 91 middle 120, crumbs 0 {  }
HALL cave 5: 0 of 28664 floor low, least 78 of 72 at (697, 118, 736) (hmoss), rim 91 middle 119, crumbs 0 {  }
HALL mine 2: 0 of 28664 floor low, least 72 of 70 at (373, 112, 155) (hmoss), rim 80 middle 91, crumbs 0 {  }
HALL mine 5: 0 of 28664 floor low, least 79 of 70 at (1168, 119, 331) (hmoss), rim 91 middle 94, crumbs 0 {  }
HALL ruin_hideout 2: 0 of 28664 floor low, least 100 of 72 at (672, 124, 218) (hmoss), rim 108 middle 110, crumbs 0 {  }
HALL ruin_hideout 5: 0 of 28664 floor low, least 98 of 72 at (810, 122, 147) (hmoss), rim 108 middle 110, crumbs 0 {  }
HALL sunken_temple 2: 0 of 14945 floor low, least 113 of 86 at (191, 137, 216) (hmoss), rim 121 middle 124, crumbs 0 {  }
HALL sunken_temple 5: 0 of 16450 floor low, least 100 of 86 at (357, 124, 393) (hmoss), rim 113 middle 126, crumbs 0 {  }
HALL delve_hold 2: 0 of 28664 floor low, least 111 of 72 at (665, 135, 46) (hmoss), rim 120 middle 122, crumbs 0 {  }
HALL delve_hold 5: 0 of 28664 floor low, least 110 of 72 at (475, 134, 266) (hmoss), rim 120 middle 122, crumbs 0 {  }
HALL spire 2: 0 of 28664 floor low, least 74 of 72 at (517, 98, 251) (hmoss), rim 82 middle 83, crumbs 0 {  }
HALL spire 5: 0 of 28664 floor low, least 75 of 72 at (469, 99, 426) (hmoss), rim 83 middle 84, crumbs 0 {  }
HALL sewer 2: 0 of 28664 floor low, least 75 of 70 at (762, 99, 419) (hmoss), rim 83 middle 84, crumbs 0 {  }
HALL sewer 5: 0 of 28664 floor low, least 77 of 70 at (953, 101, 644) (hmoss), rim 83 middle 84, crumbs 0 {  }
HALL warren 2: 0 of 28664 floor low, least 58 of 56 at (147, 82, 143) (root), rim 66 middle 80, crumbs 0 {  }
HALL warren 5: 0 of 28664 floor low, least 58 of 56 at (664, 82, 251) (root), rim 66 middle 78, crumbs 0 {  }
HALL flooded_depth 2: 0 of 28664 floor low, least 74 of 72 at (253, 98, 397) (hmoss), rim 92 middle 123, crumbs 0 {  }
HALL flooded_depth 5: 0 of 28664 floor low, least 76 of 72 at (165, 100, 462) (drock), rim 92 middle 123, crumbs 0 {  }
HALL lava_depth 2: 0 of 28664 floor low, least 75 of 72 at (424, 99, 193) (sbasalt), rim 90 middle 119, crumbs 0 {  }
HALL lava_depth 5: 0 of 28664 floor low, least 76 of 72 at (559, 100, 559) (sbasalt), rim 91 middle 117, crumbs 0 {  }
HALL lair 2: 0 of 28664 floor low, least 77 of 72 at (463, 101, 194) (hmoss), rim 91 middle 119, crumbs 1 { "drock": [(447, 54, 462), 81] }
HALL lair 5: 0 of 28664 floor low, least 77 of 72 at (859, 101, 470) (hmoss), rim 90 middle 119, crumbs 3 { "rope": [(930, 8, 588), 18], "drock": [(864, 54, 722), 1] }
HALL crypt 2: 0 of 28664 floor low, least 87 of 72 at (201, 111, 445) (hmoss), rim 101 middle 112, crumbs 0 {  }
HALL crypt 5: 0 of 28664 floor low, least 98 of 72 at (938, 122, 729) (hmoss), rim 108 middle 110, crumbs 0 {  }
HALL beast_nest 2: 0 of 28664 floor low, least 75 of 72 at (259, 99, 272) (hmoss), rim 85 middle 104, crumbs 1 { "rope": [(124, 8, 315), 18] }
HALL beast_nest 5: 0 of 28664 floor low, least 75 of 72 at (154, 99, 153) (hmoss), rim 85 middle 104, crumbs 1 { "rope": [(178, 8, 384), 18] }
HALL insect_hive 2: 0 of 28664 floor low, least 82 of 70 at (350, 106, 552) (hmoss), rim 95 middle 95, crumbs 0 {  }
HALL insect_hive 5: 0 of 28664 floor low, least 82 of 70 at (580, 122, 125) (hmoss), rim 95 middle 95, crumbs 0 {  }
HALL oubliette 2: 0 of 28664 floor low, least 74 of 64 at (396, 98, 133) (hmoss), rim 89 middle 96, crumbs 0 {  }
HALL oubliette 5: 0 of 28664 floor low, least 85 of 64 at (251, 109, 467) (hmoss), rim 95 middle 96, crumbs 0 {  }
HALL smugglers_cove 2: 0 of 28664 floor low, least 68 of 64 at (184, 92, 433) (drock), rim 83 middle 111, crumbs 0 {  }
HALL smugglers_cove 5: 0 of 28664 floor low, least 67 of 64 at (288, 91, 165) (drock), rim 82 middle 111, crumbs 0 {  }
HALL haunted_manor 2: 0 of 28664 floor low, least 110 of 86 at (153, 134, 237) (hmoss), rim 118 middle 120, crumbs 0 {  }
HALL haunted_manor 5: 0 of 28664 floor low, least 109 of 86 at (441, 133, 242) (hmoss), rim 118 middle 120, crumbs 0 {  }
HALL ice_cavern 2: 0 of 28664 floor low, least 78 of 72 at (331, 102, 292) (drock), rim 92 middle 122, crumbs 0 {  }
HALL ice_cavern 5: 0 of 28664 floor low, least 77 of 72 at (545, 101, 412) (hmoss), rim 92 middle 121, crumbs 0 {  }
HALL fey_hollow 2: 0 of 28664 floor low, least 94 of 86 at (406, 118, 301) (hmoss), rim 115 middle 115, crumbs 0 {  }
HALL fey_hollow 5: 0 of 28663 floor low, least 88 of 86 at (364, 112, 37) (hmoss), rim 114 middle 115, crumbs 0 {  }
HALL cult_shrine 2: 0 of 16133 floor low, least 104 of 86 at (475, 128, 266) (hmoss), rim 117 middle 126, crumbs 0 {  }
HALL cult_shrine 5: 0 of 16020 floor low, least 112 of 86 at (364, 136, 37) (hmoss), rim 121 middle 124, crumbs 0 {  }
HALL siege_tunnel 2: 0 of 28664 floor low, least 99 of 64 at (226, 123, 533) (hmoss), rim 108 middle 110, crumbs 0 {  }
HALL siege_tunnel 5: 0 of 28664 floor low, least 66 of 64 at (364, 90, 37) (hmoss), rim 74 middle 83, crumbs 0 {  }
HALL vault_library 2: 0 of 28664 floor low, least 85 of 68 at (454, 109, 316) (hmoss), rim 98 middle 98, crumbs 0 {  }
HALL vault_library 5: 0 of 28664 floor low, least 70 of 68 at (211, 94, 511) (hmoss), rim 82 middle 85, crumbs 0 {  }
  [FAIL] LH3 :: 4 caverns with rock loose in the air: lair 2, lair 5, beast_nest 2, beast_nest 5
SUMMARY: 3 passed, 1 failed
```

**test_lord_roofs** (rc=1, 325 s)
```
PASS lines: 553
  [FAIL] LR2 :: boss_pillar_troll in mine tier 3: room to raise it in 95
  [FAIL] LR2 :: boss_pillar_troll in mine tier 5: room to raise it in 95
  [FAIL] LR2 :: boss_goblin_warchief in warren tier 5: room to raise it in 94
  [FAIL] LR2 :: boss_rat_king in warren tier 5: room to raise it in 93
  [FAIL] LR2 :: boss_pillar_troll in cave tier 5: room to raise it in 95
  [FAIL] LR2 :: boss_hive_queen in insect_hive tier 2: room to raise it in 95
  [FAIL] LR2 :: boss_hive_queen in insect_hive tier 3: room to raise it in 92
  [FAIL] LR3 :: boss_hive_queen in insect_hive tier 3: a plain blow in 95
```

**test_roost_beast** (rc=0, 69 s)
```
SUMMARY: 24/24 PASS, 0 FAIL
```

**test_site_dungeon_plan** (rc=0, 549 s)
```
SUMMARY: 134/134 PASS, 0 FAIL
```

**test_lord_roofs is NOT at 0 red:** the whole red list stands above, every FAIL line. No lord strikes through a roof (LR1 is 100 of a hundred everywhere); what falls short is the room to raise a blow (LR2, 92 to 95 of a hundred) and one plain blow (LR3).

**test_dungeon_roost RO2, seed 0 only:** 24.2 m of clear floor where 26 are wanted, and "FIGHT_ROOM_TIGHT:L2R03:194<208"; seeds 1, 2 and 3 have 26.4, 27.5 and 26.8 m. On claude/prod-roost-beast the suite was green on 23 December (c2fe7b27, by GT3), so by that it comes with the join of the raised halls. Neither parent of this commit was run again here.

**test_lord_halls LH3** is the same red as on claude/prod-content 98de7669 (RES_1224_013708_dungeons.md), the same four halls; it is that branch's and not the join's.

