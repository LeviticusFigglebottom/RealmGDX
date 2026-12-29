# Result 1229_190308_dungeons_r29_gt8 (final, 29 December 21:01 UTC, by GT8)
- branch: claude/prod-dungeons-r29@f4f250df; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, direct runs, up to 3 jobs on 4 cores

Taken whole by GT8. test_site_puzzles_by_hand runs in parts (all but PH6 at once; PH6 by place laid out by hand and by seed), test_site_dungeon_build in seven parts of four kinds.

**test_site_puzzles, 25 of 27, 43 SCRIPT ERRORs, all one line:** `SitePuzzleModels.goal` (site_puzzle_models.gd:249), model "train", reads `P.n` and finds no `n`; called from site_puzzles.gd:335 while it builds a puzzle. S1 fails with it or beside it: of 1008 plans, five of the first named are haunted_manor puzzles (tiers 4 and 6) with NO_LOGIC_WAY. P1: the families use 14 models, and the row wants the core rules to hold at least one more than are used, which they do not. On fed5ee5cde, on which the branch stands, the model "train" does not exist yet (13 models) and P1 is green: the new model is not entered in the core rules, and what reads `P.n` meets a puzzle of it without one. The rest of that run: row FED5EE5C.

On fed5ee5cde test_site_puzzles is all green, 27 of 27, no SCRIPT ERROR, S1 with all 3984 puzzles proved: P1, S1 and the errors are this branch's.

**test_site_puzzles_by_hand, everything but PH6 (row byhand_all_but_PH6): 25 of 26.** The red one, PH1 `s3_site_12 pz1 pressure_plates plate4`, is known and mended in 9c8ba4b5, which this branch does not have.
PH6 (played from the door to the end) comes by place and by seed; from the second half on with a copy of the test that leaves out the rows already answered, nothing else changed.

**The six places laid out by hand are played from the door to the end, all green** (borrowed_supper, drowned_choir, house_that_counts, last_shift, tower_downward, widows_light).
**test_site_dungeon_build:** one red, `beast_nest` seed 8919 tier 2, level 0: the stair K00 cannot be reached. The same seed and stair were red on claude/prod-content on 23 December (1223_113102); and it is red on fed5ee5cde too (row FED5EE5C_build_beast_nest), so not of this branch. All other kinds are green.

**test_site_puzzles_by_hand, PH6: all twelve seeds and the six places laid out by hand, 150 places, are played from the door to the end, all green.**

| suite | verdict | rc | s | SCRIPT ERROR | leak/orphan lines |
|---|---|---|---|---|---|
| FED5EE5C_build_beast_nest | **FAIL** | 1 | 96 | 0 | 0 |
| FED5EE5C_test_site_puzzles | PASS | 0 | 312 | 0 | 0 |
| build_part1 | PASS | 0 | 325 | 0 | 0 |
| build_part2 | PASS | 0 | 389 | 0 | 0 |
| build_part3 | PASS | 0 | 421 | 0 | 0 |
| build_part4 | PASS | 0 | 546 | 0 | 0 |
| build_part5 | **FAIL** | 1 | 388 | 0 | 0 |
| build_part6 | PASS | 0 | 425 | 0 | 0 |
| build_part7 | PASS | 0 | 388 | 0 | 0 |
| byhand_PH6_borrowed_supper | PASS | 0 | 386 | 0 | 0 |
| byhand_PH6_drowned_choir | PASS | 0 | 385 | 0 | 0 |
| byhand_PH6_house_that_counts | PASS | 0 | 321 | 0 | 0 |
| byhand_PH6_last_shift | PASS | 0 | 388 | 0 | 0 |
| byhand_PH6_seed1 | PASS | 0 | 988 | 0 | 0 |
| byhand_PH6_seed10 | PASS | 0 | 916 | 0 | 0 |
| byhand_PH6_seed11 | PASS | 0 | 713 | 0 | 0 |
| byhand_PH6_seed12 | PASS | 0 | 957 | 0 | 0 |
| byhand_PH6_seed2 | PASS | 0 | 749 | 0 | 0 |
| byhand_PH6_seed3 | PASS | 0 | 887 | 0 | 0 |
| byhand_PH6_seed4 | PASS | 0 | 723 | 0 | 0 |
| byhand_PH6_seed5 | PASS | 0 | 671 | 0 | 0 |
| byhand_PH6_seed6 | PASS | 0 | 698 | 0 | 0 |
| byhand_PH6_seed7 | PASS | 0 | 771 | 0 | 0 |
| byhand_PH6_seed8 | PASS | 0 | 539 | 0 | 0 |
| byhand_PH6_seed9 | PASS | 0 | 878 | 0 | 0 |
| byhand_PH6_tower_downward | PASS | 0 | 431 | 0 | 0 |
| byhand_PH6_widows_light | PASS | 0 | 88 | 0 | 0 |
| byhand_all_but_PH6 | **FAIL** | 1 | 624 | 0 | 0 |
| test_last_procession | PASS | 0 | 56 | 0 | 0 |
| test_site_presets | PASS | 0 | 291 | 0 | 0 |
| test_site_puzzles | **FAIL** | 1 | 249 | 43 | 0 |

**FED5EE5C_build_beast_nest** (rc=1, 96 s)
```
  [FAIL] [W:beast_nest] 4 seeds, 10 levels walk clean (styles { "den": 10 }) -- seed 8919 tier 2 L0: ["UNREACHABLE_LINK:K00@(381, 36, 416)", "STAIR_TOP_UNREACHABLE:K00:up"]
SUMMARY: 3/4 PASS, 1 FAIL
(tail)
  [PASS] [O:beast_nest] every pack placed reachable in its room (or the nearest standable one), deterministic -- 69 bodies, 0 spilled to a neighbouring room, 0 trimmed in tight rooms, occupants mean 789 ms
  [PASS] [D:beast_nest] same plan same voxel_hash, next seed differs -- b5d4913cb656 / 6424909a6e09
  [PASS] [X:beast_nest] fast flood agrees with DungeonWalkability._WalkGrid on reached rooms (level 0) -- whole-volume 5243 ms (95579 cells) vs fast 896 ms (95579 stands)
levels built and walked: 10
time 41.9 s
SUMMARY: 3/4 PASS, 1 FAIL
```

**FED5EE5C_test_site_puzzles** (rc=0, 312 s)
```
=== 27 passed, 0 failed ===
```

**build_part1** (rc=0, 325 s)
```
SUMMARY: 16/16 PASS, 0 FAIL
```

**build_part2** (rc=0, 389 s)
```
SUMMARY: 16/16 PASS, 0 FAIL
```

**build_part3** (rc=0, 421 s)
```
SUMMARY: 16/16 PASS, 0 FAIL
```

**build_part4** (rc=0, 546 s)
```
SUMMARY: 16/16 PASS, 0 FAIL
```

**build_part5** (rc=1, 388 s)
```
  [FAIL] [W:beast_nest] 4 seeds, 10 levels walk clean (styles { "den": 10 }) -- seed 8919 tier 2 L0: ["UNREACHABLE_LINK:K00@(381, 36, 416)", "STAIR_TOP_UNREACHABLE:K00:up"]
SUMMARY: 15/16 PASS, 1 FAIL
(tail)
  [PASS] [O:insect_hive] every pack placed reachable in its room (or the nearest standable one), deterministic -- 124 bodies, 0 spilled to a neighbouring room, 0 trimmed in tight rooms, occupants mean 1766 ms
  [PASS] [D:insect_hive] same plan same voxel_hash, next seed differs -- 6336e16ac3e2 / 715da4e0dd3b
  [PASS] [X:insect_hive] fast flood agrees with DungeonWalkability._WalkGrid on reached rooms (level 0) -- whole-volume 13315 ms (179471 cells) vs fast 2656 ms (179471 stands)
levels built and walked: 40
time 334.0 s
SUMMARY: 15/16 PASS, 1 FAIL
```

**build_part6** (rc=0, 425 s)
```
SUMMARY: 16/16 PASS, 0 FAIL
```

**build_part7** (rc=0, 388 s)
```
SUMMARY: 16/16 PASS, 0 FAIL
```

**byhand_PH6_borrowed_supper** (rc=0, 386 s)
```
SUMMARY: 25/25 PASS, 0 FAIL
```

**byhand_PH6_drowned_choir** (rc=0, 385 s)
```
SUMMARY: 25/25 PASS, 0 FAIL
```

**byhand_PH6_house_that_counts** (rc=0, 321 s)
```
SUMMARY: 25/25 PASS, 0 FAIL
```

**byhand_PH6_last_shift** (rc=0, 388 s)
```
SUMMARY: 25/25 PASS, 0 FAIL
```

**byhand_PH6_seed1** (rc=0, 988 s)
```
SUMMARY: 13/13 PASS, 0 FAIL
```

**byhand_PH6_seed10** (rc=0, 916 s)
```
SUMMARY: 13/13 PASS, 0 FAIL
```

**byhand_PH6_seed11** (rc=0, 713 s)
```
SUMMARY: 13/13 PASS, 0 FAIL
```

**byhand_PH6_seed12** (rc=0, 957 s)
```
SUMMARY: 13/13 PASS, 0 FAIL
```

**byhand_PH6_seed2** (rc=0, 749 s)
```
SUMMARY: 13/13 PASS, 0 FAIL
```

**byhand_PH6_seed3** (rc=0, 887 s)
```
SUMMARY: 13/13 PASS, 0 FAIL
```

**byhand_PH6_seed4** (rc=0, 723 s)
```
SUMMARY: 13/13 PASS, 0 FAIL
```

**byhand_PH6_seed5** (rc=0, 671 s)
```
SUMMARY: 13/13 PASS, 0 FAIL
```

**byhand_PH6_seed6** (rc=0, 698 s)
```
SUMMARY: 13/13 PASS, 0 FAIL
```

**byhand_PH6_seed7** (rc=0, 771 s)
```
SUMMARY: 13/13 PASS, 0 FAIL
```

**byhand_PH6_seed8** (rc=0, 539 s)
```
SUMMARY: 13/13 PASS, 0 FAIL
```

**byhand_PH6_seed9** (rc=0, 878 s)
```
SUMMARY: 13/13 PASS, 0 FAIL
```

**byhand_PH6_tower_downward** (rc=0, 431 s)
```
SUMMARY: 25/25 PASS, 0 FAIL
```

**byhand_PH6_widows_light** (rc=0, 88 s)
```
SUMMARY: 2/2 PASS, 0 FAIL
```

**byhand_all_but_PH6** (rc=1, 624 s)
```
  [FAIL] PH1 9801 tangles, every one has a way on -- ["s3_site_12 pz1 pressure_plates: [\"plate4\", (0.0, 0.0)] refused in "]
SUMMARY: 25/26 PASS, 1 FAIL
(tail)
  [PASS] PH5 planted: the torch put out, the words are the old ones -- [@interact] Strike a light to it
  [PASS] PH5 with a torch in his hand he lights it from the torch -- [@interact] Strike a light to it / [@interact] Light it from your torch
  [PASS] PH5 a thing let fall sinks the next plate; a foe on a sunken one gets the darts and all come up -- s1_site_8 3,12;0;0
  [PASS] PH5 the key is for what he looks at (levers of s2_site_2, 112 places, 8 more are inside the next thing) -- 0 wrong []
  [PASS] PH5 the needle stays where the last try left it, for whoever comes later -- s2_site_2 4 of 5, at -0.66
SUMMARY: 25/26 PASS, 1 FAIL
```

**test_last_procession** (rc=0, 56 s)
```
```

**test_site_presets** (rc=0, 291 s)
```
SUMMARY: 91/91 PASS, 0 FAIL, 257.3 s
```

**test_site_puzzles** (rc=1, 249 s)
```
  [FAIL] [P1] families use >= 12 distinct models, all known to the core rules -- ["pools", "train", "flip_ring", "balance", "beam", "tones", "lineage", "seal", "lock", "plates", "rings", "levers", "pipes", "push"]
SCRIPT ERROR: Invalid access to property or key 'n' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'n' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'n' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'n' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'n' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'n' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'n' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'n' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'n' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'n' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'n' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'n' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'n' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'n' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'n' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'n' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'n' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'n' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'n' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'n' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'n' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'n' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'n' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'n' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'n' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'n' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'n' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'n' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'n' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'n' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'n' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'n' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'n' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'n' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'n' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'n' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'n' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'n' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'n' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'n' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'n' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'n' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'n' on a base object of type 'Dictionary'.
  [FAIL] [S1] 1008 plans, 3984 puzzles: every one proved (solvable, shortest, skip, main-way alternative, clues before) -- ["haunted_manor/21362/t4 NO_LOGIC_WAY:pz3", "haunted_manor/37200/t4 NO_LOGIC_WAY:pz3", "haunted_manor/45119/t4 NO_LOGIC_WAY:pz4", "haunted_manor/5786/t6 NO_LOGIC_WAY:pz4", "haunted_manor/45381/t6 NO_LOGIC_WAY:pz4"]
=== 25 passed, 2 failed ===
(tail)
  [PASS] [F4] planted: a puzzle whose only skips need an item is rejected -- ["NO_SKIP:t_beam"]
  [PASS] [S12] 3320 throws of 12 models: each starts unsolved and has a way -- []
  [PASS] [F12] planted: two linked rings, one of them moved alone, are rejected (167 of the throws would be so) -- ["NO_LOGIC_WAY:t_dials"]
  sample: The ancestors' niches | grade 2 | room L1R01 | clue in L1R00: An inscription: 'Seorric, child of Eachann, laid beside the one who bore them.' | clue in L1R00: An inscription: 'Ciaread, child of Somhairle, laid beside the one who bore them.' | clue in L1R00: An inscription: 'Eachann, child 
  [PASS] [T1] the riddles' own runtime under 90 s -- 66561 ms, beside 126610 ms for the plans
=== 25 passed, 2 failed ===
```
