# Result 1224_191029_dungeons (final, 22:50 UTC, by GT8)
- branch: claude/prod-cave-walls@0f9df624; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | verdict | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|---|
| BASE_162dd335_build_beast_nest | PASS | 0 | 84 | 0 | 0 |
| BASE_162dd335_wide_bodies_ice_cavern | **FAIL** | 1 | 62 | 0 | 0 |
| again_alone_test_site_puzzles | **FAIL** | 1 | 151 | 0 | 0 |
| build_1 | PASS | 0 | 850 | 0 | 0 |
| build_2 | PASS | 0 | 870 | 0 | 0 |
| build_3 | PASS | 0 | 877 | 0 | 0 |
| build_4 | **FAIL** | 1 | 741 | 0 | 0 |
| op_and_lambda_lint | PASS | 0 | 181 | 0 | 0 |
| play_2seeds_1 | PASS | 0 | 409 | 0 | 0 |
| play_2seeds_2 | PASS | 0 | 493 | 0 | 0 |
| play_2seeds_3 | PASS | 0 | 503 | 0 | 0 |
| play_2seeds_4 | PASS | 0 | 443 | 0 | 0 |
| test_barrow_ways_round | PASS | 0 | 312 | 0 | 0 |
| test_site_content | **FAIL** | 1 | 331 | 0 | 0 |
| test_site_dungeon_plan | PASS | 0 | 621 | 0 | 0 |
| test_site_kept | PASS | 0 | 2992 | 0 | 0 |
| test_site_presets | **FAIL** | 1 | 304 | 0 | 0 |
| test_site_puzzles | **FAIL** | 1 | 153 | 0 | 0 |
| test_wide_bodies | **FAIL** | 1 | 630 | 0 | 0 |

All 27 rows whole: `RES_1224_191029_dungeons_rows.md` (GT8 may push only RES_*.md files, so not in rows/*.jsonl; every line is one row).

**BASE_162dd335_build_beast_nest** (rc=0, 84 s)
```
SUMMARY: 4/4 PASS, 0 FAIL
```

**BASE_162dd335_wide_bodies_ice_cavern** (rc=1, 62 s)
```
  [FAIL] WB5 16 bodies fielded, 0 wide ones, 0 stand too near a wall and are not named []
SUMMARY: 5 passed, 1 failed
(tail)
  [PASS] WB1 103 figures in 5 widths, [] without a radius
  [PASS] WB1 a boss of 1.13 m asks for 12 cells
levels 2, walks 2, longest graph 783 ms, longest change of width 0.58 ms
  [PASS] WB2 2 walks: 0 species shut in, 0 no more to the door
  [PASS] WB3 16 pushes against the walls, 0 ended too near []
  [PASS] WB4 10 put in tight places, 0 stayed there []
  [FAIL] WB5 16 bodies fielded, 0 wide ones, 0 stand too near a wall and are not named []
SUMMARY: 5 passed, 1 failed
```

**again_alone_test_site_puzzles** (rc=1, 151 s)
```
  [FAIL] [T1] runtime under 90 s -- 113429 ms
=== 22 passed, 1 failed ===
(tail)
  [PASS] [A6] reset returns the start state (no softlock)
  [PASS] [F1] planted: an unsolvable mirror grid is rejected -- ["SOLUTION_FAILS:t_beam:logic", "UNSOLVABLE:t_beam", "LOGIC_UNSOLVABLE:t_beam"]
  [PASS] [F2] planted: a clue behind its own puzzle is rejected (the honest one passes) -- L0R01 behind L0R02: ["CLUE_BEHIND_PUZZLE:t_seal:L0R01"]
  [PASS] [F3] planted: a main-way puzzle without another way is rejected -- ["SPINE_NO_ALT:t_plates"]
  [PASS] [F4] planted: a puzzle whose only skips need an item is rejected -- ["NO_SKIP:t_beam"]
  sample: The ancestors' niches | grade 2 | room L0R06 | clue in L2R02: An inscription: 'Seorric, child of Eachann, laid beside the one who bore them.' | clue in L0R05: An inscription: 'Ciaread, child of Somhairle, laid beside the one who bore them.' | clue in L2R02: An inscription: 'Eachann, child 
  [FAIL] [T1] runtime under 90 s -- 113429 ms
=== 22 passed, 1 failed ===
```

**build_1** (rc=0, 850 s)
```
SUMMARY: 28/28 PASS, 0 FAIL
```

**build_2** (rc=0, 870 s)
```
SUMMARY: 24/24 PASS, 0 FAIL
```

**build_3** (rc=0, 877 s)
```
SUMMARY: 24/24 PASS, 0 FAIL
```

**build_4** (rc=1, 741 s)
```
  [FAIL] [W:beast_nest] 4 seeds, 10 levels walk clean (styles { "den": 10 }) -- seed 8919 tier 2 L0: ["UNREACHABLE_LINK:K00@(381, 36, 416)", "STAIR_TOP_UNREACHABLE:K00:up"]
SUMMARY: 23/24 PASS, 1 FAIL
(tail)
  [PASS] [X:oubliette] fast flood agrees with DungeonWalkability._WalkGrid on reached rooms (level 0) -- whole-volume 10310 ms (205070 cells) vs fast 1600 ms (205067 stands)
  [PASS] [W:vault_library] 4 seeds, 10 levels walk clean (styles { "lattice": 9, "drift": 1 }) -- build mean 14131 ms max 19724, walk mean 7027 ms max 12026, 70.5 s wall
  [PASS] [O:vault_library] every pack placed reachable in its room (or the nearest standable one), deterministic -- 140 bodies, 0 spilled to a neighbouring room, 0 trimmed in tight rooms, occupants mean 4192 ms
  [PASS] [D:vault_library] same plan same voxel_hash, next seed differs -- 616b545af576 / 429bc5d817b2
  [PASS] [X:vault_library] fast flood agrees with DungeonWalkability._WalkGrid on reached rooms (level 0) -- whole-volume 11900 ms (218068 cells) vs fast 2861 ms (218065 stands)
levels built and walked: 60
time 700.5 s
SUMMARY: 23/24 PASS, 1 FAIL
```

**op_and_lambda_lint** (rc=0, 181 s)
```
78 passed in 20.35s
```

**play_2seeds_1** (rc=0, 409 s)
```
SUMMARY: 9/9 PASS, 0 FAIL
```

**play_2seeds_2** (rc=0, 493 s)
```
SUMMARY: 8/8 PASS, 0 FAIL
```

**play_2seeds_3** (rc=0, 503 s)
```
SUMMARY: 8/8 PASS, 0 FAIL
```

**play_2seeds_4** (rc=0, 443 s)
```
SUMMARY: 8/8 PASS, 0 FAIL
```

**test_barrow_ways_round** (rc=0, 312 s)
```
BARROW_WAYS_ROUND_SUMMARY: passed=3 failed=0
```

**test_site_content** (rc=1, 331 s)
```
  [FAIL] SC1 2100 of 2100 plans fall short
  [FAIL] SC2 6 hand-made; borrowed_supper (hold): own 0 of 1; widows_light (hold): own 0 of 1; house_that_counts (hold): own 0 of 1; last_shift (hold): own 0 of 1; tower_downward (hold): own 0 of 1; drowned_choir (hold): own 0 of 1
SUMMARY test_site_content: 1 passed, 2 failed
27 rows
```

**test_site_dungeon_plan** (rc=0, 621 s)
```
SUMMARY: 134/134 PASS, 0 FAIL
```

**test_site_kept** (rc=0, 2992 s)
```
SUMMARY test_site_kept: 16 passed, 0 failed
```

**test_site_presets** (rc=1, 304 s)
```
  [FAIL] [P2b:tower_downward] room to fight, clear height, ways wide enough, after dressing -- ["L0 WAY_NARROW:L0E01:40<48@(256, 120, 214)"]
SUMMARY: 64/65 PASS, 1 FAIL, 269.0 s
(tail)
  [PASS] [F7] a puzzle that cannot be solved is caught
  [PASS] [F8] a hidden door with no clue is caught
  [PASS] [F9] one plan twice reads as alike
  [PASS] [F10] a mouth of the wrong kind or depth never takes it
  [PASS] [F13] two notes on one spot are caught
  [PASS] [F11] a secret nobody can find is caught by the play
  [PASS] [F12] a view walled up is caught
SUMMARY: 64/65 PASS, 1 FAIL, 269.0 s
```

**test_site_puzzles** (rc=1, 153 s)
```
  [FAIL] [T1] runtime under 90 s -- 119397 ms
=== 22 passed, 1 failed ===
(tail)
  [PASS] [A6] reset returns the start state (no softlock)
  [PASS] [F1] planted: an unsolvable mirror grid is rejected -- ["SOLUTION_FAILS:t_beam:logic", "UNSOLVABLE:t_beam", "LOGIC_UNSOLVABLE:t_beam"]
  [PASS] [F2] planted: a clue behind its own puzzle is rejected (the honest one passes) -- L0R01 behind L0R02: ["CLUE_BEHIND_PUZZLE:t_seal:L0R01"]
  [PASS] [F3] planted: a main-way puzzle without another way is rejected -- ["SPINE_NO_ALT:t_plates"]
  [PASS] [F4] planted: a puzzle whose only skips need an item is rejected -- ["NO_SKIP:t_beam"]
  sample: The ancestors' niches | grade 2 | room L0R06 | clue in L2R02: An inscription: 'Seorric, child of Eachann, laid beside the one who bore them.' | clue in L0R05: An inscription: 'Ciaread, child of Somhairle, laid beside the one who bore them.' | clue in L2R02: An inscription: 'Eachann, child 
  [FAIL] [T1] runtime under 90 s -- 119397 ms
=== 22 passed, 1 failed ===
```

**test_wide_bodies** (rc=1, 630 s)
```
  [FAIL] WB4 388 put in tight places, 1 stayed there ["ice_cavern/s1/L1 L1R00 a boss of 1.13 m from (872, 24, 328), ends at (839, 24, 329)"]
SUMMARY: 5 passed, 1 failed
(tail)
levels 54, walks 59, longest graph 2317 ms, longest change of width 3.89 ms
  TOO TIGHT for its width, goes narrower: canyon_wyvern in ["dragon_roost/s1/L1 L1R03 (goes as one of 12 cells, wants 15)"]
  SQUEEZED ice_cavern/s1/L1 L1R00 ["a boss of 1.13 m"]: 2 of 157 steps
  [PASS] WB2 59 walks: 0 species shut in, 0 no more to the door
  [PASS] WB3 472 pushes against the walls, 0 ended too near []
  [FAIL] WB4 388 put in tight places, 1 stayed there ["ice_cavern/s1/L1 L1R00 a boss of 1.13 m from (872, 24, 328), ends at (839, 24, 329)"]
  [PASS] WB5 463 bodies fielded, 9 wide ones, 0 stand too near a wall and are not named []
SUMMARY: 5 passed, 1 failed
```

test_site_dungeon_play runs with --seeds 2, in four parts by --kinds: its default of 8 seeds needs about two hours.
test_site_dungeon_build runs at its own seeds in four parts by --kinds (build_1 to _4).
**build_4, beast_nest seed 8919 tier 2 (a stair out of reach) comes with the content branch:** the same place was red on claude/prod-content a6cbcbc2 on 23 December (RES_1223_113102), and it is green (4 of 4) on claude/prod-puzzles-by-hand 162dd335, which has none of that branch (BASE_162dd335_build_beast_nest, the same seeds).

**test_site_presets P2b is the old one of the content branch:** tower_downward, one way 40 wide where 48 are wanted, red on claude/prod-content 98de7669 too (RES_1224_013708); green on claude/prod-puzzles-by-hand 162dd335 and claude/prod-words-whole 5f76546d.

**test_site_puzzles is red only in T1, and that is the branch, not the load: 113.4 s of 90 with every other game suspended** (119.4 s with three beside it). On the same box, quiet: 56.7 s on claude/prod-words-whole 5f76546d (alone) and 64.6 s on claude/prod-hands-torch a7a073fd (nearly alone). So the plans or their riddles take about twice as long here; which of them is not traced. (This branch does not hold 162dd335 yet, and the test file itself is older here, so a merge may already mend it.) Every other row is green.

**test_wide_bodies WB4: one boss stays stuck,** ice_cavern seed 1 level 1, room L1R00, 1.13 m wide, put at (872, 24, 328). On claude/prod-puzzles-by-hand 162dd335, which has neither the content branch nor the new cave walls, no boss stays stuck in the ice cavern, of 10 bodies put in tight places there (BASE_162dd335_wide_bodies_ice_cavern). So it comes with one of those two; which one is not traced. (WB5 is red in that short run only because the one kind fields no wide body.)

