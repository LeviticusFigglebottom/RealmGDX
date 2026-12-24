# Result 1224_013708_dungeons (part, 5 to come, 02:28 UTC, by GT8)
- branch: claude/prod-content@98de7669; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|
| test_lord_halls | 1 | 434 | 0 | 0 |
| test_site_content | 1 | 320 | 0 | 0 |
| test_site_dungeon_plan | 0 | 585 | 0 | 0 |
| test_site_kept | 0 | 2476 | 0 | 0 |

All 27 rows whole: `RES_1224_013708_dungeons_rows.md` (GT8 may push only RES_*.md files, so not in rows/*.jsonl; every line is one row).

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

test_site_closed is not on this branch (it lives on the line of claude/prod-puzzles-by-hand), so it was not run here.

**test_lord_halls LH3, read from the HALL lines:** every floor column is clear (0 low in all 50 halls). What hangs loose is mostly not rock: beast_nest 2 and 5 have one piece of `rope` each, 18 voxels, at y 8; lair 5 has 3 pieces, among them the same 18 voxels of rope and one single voxel of `drock` at (864, 54, 722). Only lair 2 is rock alone: 81 voxels of `drock` at (447, 54, 462).

**test_site_content SC1 and SC2 are the known reds of this branch,** as on 23 December: DB's half (own.json, riddles, families) is not here yet. Its CONTENT lines are in the rows file.

