# Result 1224_013708_dungeons (final, 02:40 UTC, by GT8)
- branch: claude/prod-content@98de7669; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|
| loops | 0 | 75 | 0 | 0 |
| op_lint | 0 | 108 | 0 | 0 |
| test_db_judge | 0 | 97 | 0 | 0 |
| test_db_kinds | 0 | 116 | 0 | 0 |
| test_lord_halls | 1 | 434 | 0 | 0 |
| test_site_content | 1 | 320 | 0 | 0 |
| test_site_dungeon_plan | 0 | 585 | 0 | 0 |
| test_site_kept | 0 | 2476 | 0 | 0 |
| test_site_presets | 1 | 384 | 0 | 0 |

All 178 rows whole: `RES_1224_013708_dungeons_rows.md` (GT8 may push only RES_*.md files, so not in rows/*.jsonl; every line is one row).

**loops** (rc=0, 75 s)
```
LOOP sewer           t2 { "hold": 12 } levels 24 (without a ring 0) rooms on a ring 100 of 172, doors gone round 104 of 176, way round median 44 m longest 53 m
DIGEST sewer t4 22b1944dabf1b3924979b44dc250dedb
LOOP sewer           t4 { "delve": 12 } levels 36 (without a ring 0) rooms on a ring 269 of 436, doors gone round 306 of 484, way round median 44 m longest 112 m
DIGEST siege_tunnel t1 ea629c2725e4938c3ab8964e4689c448
LOOP siege_tunnel    t1 { "hold": 12 } levels 12 (without a ring 0) rooms on a ring 74 of 140, doors gone round 77 of 148, way round median 44 m longest 74 m
DIGEST siege_tunnel t2 87c7f4cb6d56aaf5df98794db5b69bb8
LOOP siege_tunnel    t2 { "hold": 12 } levels 24 (without a ring 0) rooms on a ring 102 of 200, doors gone round 105 of 203, way round median 44 m longest 44 m
DIGEST siege_tunnel t4 f5333634de23de61532634c8facff1a4
LOOP siege_tunnel    t4 { "delve": 12 } levels 36 (without a ring 0) rooms on a ring 228 of 428, doors gone round 240 of 450, way round median 44 m longest 74 m
DIGEST smugglers_cove t1 e8c08604a01ffbd45f30e1c3ab740508
LOOP smugglers_cove  t1 { "hold": 9, "den": 3 } levels 12 (without a ring 3) rooms on a ring 41 of 110, doors gone round 48 of 114, way round median 45 m longest 99 m
DIGEST smugglers_cove t2 1aacbbcd27f1c326efc6630ab6b30e8c
LOOP smugglers_cove  t2 { "hold": 12 } levels 24 (without a ring 0) rooms on a ring 98 of 154, doors gone round 101 of 157, way round median 45 m longest 77 m
DIGEST smugglers_cove t4 c6518d357de490a375dcb483055e5b60
LOOP smugglers_cove  t4 { "delve": 12 } levels 36 (without a ring 0) rooms on a ring 221 of 411, doors gone round 263 of 458, way round median 45 m longest 78 m
DIGEST spire t1 9f45b1f3d1d183a4e32bb1ee44aca2c8
LOOP spire           t1 { "hold": 12 } levels 23 (without a ring 11) rooms on a ring 49 of 98, doors gone round 51 of 89, way round median 44 m longest 53 m
DIGEST spire t2 7aa491cce8d0c8fb60d52bd7ce57e113
LOOP spire           t2 { "hold": 12 } levels 17 (without a ring 4) rooms on a ring 52 of 69, doors gone round 52 of 65, way round median 44 m longest 53 m
DIGEST spire t4 f2191c97ac3b29f2735ac0c08cde7de8
LOOP spire           t4 { "delve": 12 } levels 96 (without a ring 71) rooms on a ring 105 of 382, doors gone round 113 of 319, way round median 44 m longest 53 m
DIGEST sunken_temple t1 2b0e34c6fe7aa5769727c71177ff26cf
LOOP sunken_temple   t1 { "hold": 12 } levels 12 (without a ring 0) rooms on a ring 54 of 124, doors gone round 55 of 125, way round median 44 m longest 74 m
DIGEST sunken_temple t2 79a4a33603d8dd60ceb97489847ea77a
LOOP sunken_temple   t2 { "hold": 12 } levels 24 (without a ring 0) rooms on a ring 110 of 186, doors gone round 110 of 188, way round median 44 m longest 74 m
DIGEST sunken_temple t4 70054bfb22a179bfb9bbdfbf1caa0e55
LOOP sunken_temple   t4 { "delve": 12 } levels 36 (without a ring 0) rooms on a ring 213 of 457, doors gone round 223 of 478, way round median 44 m longest 74 m
DIGEST vault_library t1 b6c17631cf11618bbe7e337683f573b5
LOOP vault_library   t1 { "hold": 12 } levels 12 (without a ring 0) rooms on a ring 59 of 126, doors gone round 65 of 133, way round median 43 m longest 100 m
DIGEST vault_library t2 0036b2665ffdf680ac5a1573cc685fc5
LOOP vault_library   t2 { "hold": 12 } levels 24 (without a ring 0) rooms on a ring 103 of 172, doors gone round 104 of 174, way round median 43 m longest 71 m
DIGEST vault_library t4 731ee227c917372e6635cf46124f99ab
LOOP vault_library   t4 { "delve": 12 } levels 36 (without a ring 0) rooms on a ring 233 of 421, doors gone round 259 of 456, way round median 43 m longest 110 m
DIGEST warren t1 49c78167b9054cf55839047d9ca5c36b
LOOP warren          t1 { "hold": 12 } levels 12 (without a ring 0) rooms on a ring 63 of 128, doors gone round 68 of 135, way round median 44 m longest 74 m
DIGEST warren t2 38fa032c4585da073876235dfc198590
LOOP warren          t2 { "hold": 12 } levels 24 (without a ring 4) rooms on a ring 92 of 156, doors gone round 96 of 157, way round median 44 m longest 76 m
DIGEST warren t4 4693224b47258916a51872bc1fc9b023
LOOP warren          t4 { "delve": 12 } levels 36 (without a ring 5) rooms on a ring 275 of 424, doors gone round 328 of 481, way round median 45 m longest 105 m
LOOP edge kinds { "open": 12892, "door": 2018, "secret": 1326, "lever_gate": 450, "oneway": 239, "crawl": 88, "bridge": 186, "flooded": 212, "collapse": 64 }
151 rows
```

**op_lint** (rc=0, 108 s)
```
78 passed in 23.38s
```

**test_db_judge** (rc=0, 97 s)
```
test_db_judge: 12 passed, 0 failed
```

**test_db_kinds** (rc=0, 116 s)
```
SUMMARY: 21/21 PASS, 0 FAIL
```

**test_lord_halls** (rc=1, 434 s)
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

**test_site_content** (rc=1, 320 s)
```
  [FAIL] SC1 2100 of 2100 plans fall short
  [FAIL] SC2 6 hand-made; borrowed_supper (hold): own 0 of 1; widows_light (hold): own 0 of 1; house_that_counts (hold): own 0 of 1; last_shift (hold): own 0 of 1; tower_downward (hold): own 0 of 1; drowned_choir (hold): own 0 of 1
SUMMARY test_site_content: 1 passed, 2 failed
27 rows
```

**test_site_dungeon_plan** (rc=0, 585 s)
```
SUMMARY: 134/134 PASS, 0 FAIL
```

**test_site_kept** (rc=0, 2476 s)
```
SUMMARY test_site_kept: 16 passed, 0 failed
```

**test_site_presets** (rc=1, 384 s)
```
  [FAIL] [P2b:tower_downward] room to fight, clear height, ways wide enough, after dressing -- ["L0 WAY_NARROW:L0E01:40<48@(256, 120, 214)"]
SUMMARY: 64/65 PASS, 1 FAIL, 341.9 s
(tail)
  [PASS] [F7] a puzzle that cannot be solved is caught
  [PASS] [F8] a hidden door with no clue is caught
  [PASS] [F9] one plan twice reads as alike
  [PASS] [F10] a mouth of the wrong kind or depth never takes it
  [PASS] [F13] two notes on one spot are caught
  [PASS] [F11] a secret nobody can find is caught by the play
  [PASS] [F12] a view walled up is caught
SUMMARY: 64/65 PASS, 1 FAIL, 341.9 s
```

test_site_closed is not on this branch (it lives on the line of claude/prod-puzzles-by-hand), so it was not run here.

**test_lord_halls LH3, read from the HALL lines:** every floor column is clear (0 low in all 50 halls). What hangs loose is mostly not rock: beast_nest 2 and 5 have one piece of `rope` each, 18 voxels, at y 8; lair 5 has 3 pieces, among them the same 18 voxels of rope and one single voxel of `drock` at (864, 54, 722). Only lair 2 is rock alone: 81 voxels of `drock` at (447, 54, 462).

**test_site_content SC1 and SC2 are the known reds of this branch,** as on 23 December: DB's half (own.json, riddles, families) is not here yet. Its CONTENT lines are in the rows file.

**test_site_presets P2b, tower_downward:** a way of 40 voxels where 48 are wanted, "L0 WAY_NARROW:L0E01:40<48@(256, 120, 214)". The same suite is 65 of 65 on claude/prod-puzzles-by-hand dabb18cb, run on the same box, so by that it is this branch's. claude/one was not run for it.

