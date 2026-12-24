# Result 1223_113102_dungeons (final, 01:23 UTC, by GT8)
- branch: claude/prod-content@a6cbcbc2; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|
| test_s_site_dungeon_reach | 1 | 137 | 0 | 1 |

All 27 rows whole: `RES_1223_113102_dungeons_rows.md` (GT8 may push only RES_*.md files, so not in rows/*.jsonl; every line is one row).

**test_s_site_dungeon_reach** (rc=1, 137 s)
```
  [FAIL] SR3 3 of 4 clues, notes and marks prompt and are read into the save (3 prompted)
SUMMARY: 6/7 PASS, 1 FAIL
(tail)
     not read: lore:lore:0 (nearest s|clue:clue:sec0:plan)
  [FAIL] SR3 3 of 4 clues, notes and marks prompt and are read into the save (3 prompted)
  [PASS] SR4 puzzle pz0 (counterweight_scales) gives to 4 presses of the interact key; what it guarded (reward) is given
  [PASS] SR5 the save round-trips clues read and puzzles solved
  [PASS] SR5 a save without them keeps the old shape
SUMMARY: 6/7 PASS, 1 FAIL
WARNING: 122 ObjectDB instances were leaked at exit (run with `--verbose` for details).
   at: cleanup (core/object/object.cpp:2609)
```

**24 December, the last part: test_s_site_dungeon_reach on a6cbcbc2 is red as before, SR3 only (6 of 7).** The test names the one that fails: "not read: lore:lore:0 (nearest s|clue:clue:sec0:plan)". Standing before the lore note, the interact key picks the clue `sec0:plan` beside it, so the note cannot be read from where it stands. The other three prompt and are read. claude/one 022f0390 is green (6 of 6, run on 23 December), so it is this branch's: either the two stand too near each other, or the key's choice between them. A guess, not tried: the new rule of claude/prod-puzzles-by-hand d19d4c80 (the key goes to what he looks at) may answer it.

This closes the request. The branch has moved on since (545b54966, WIP); nothing of that was run.


## The rows of the session before (23 December)

- branch: claude/prod-content@9d3e7139; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|
| BASE_build_beast_nest | 0 | 73 | 0 | 0 |
| BASE_test_db_bots | 0 | 613 | 0 | 0 |
| BASE_test_db_kinds | 0 | 84 | 0 | 0 |
| BASE_test_s_site_dungeon_reach | 0 | 185 | 0 | 1 |
| BASE_test_save_memory | 0 | 278 | 0 | 1 |
| BASE_test_site_dungeon_plan | 0 | 342 | 0 | 0 |
| NEWER_0e2da5ad_test_db_kinds | 1 | 133 | 0 | 0 |
| NEWER_0e2da5ad_test_s_site_dungeon_reach | 1 | 177 | 0 | 1 |
| NEWER_0e2da5ad_test_site_dungeon_plan | 1 | 631 | 0 | 0 |
| again_test_db_bots | 1 | 1068 | 0 | 0 |
| again_test_save_memory | 0 | 303 | 0 | 1 |
| build_a | 1 | 1528 | 0 | 0 |
| build_b | 0 | 1322 | 0 | 0 |
| content_12seeds | 1 | 224 | 0 | 0 |
| data_tools | 1 | 1254 | 0 | 0 |
| entrance_0 | 0 | 1371 | 0 | 0 |
| entrance_1 | 0 | 1354 | 0 | 0 |
| entrance_2 | 0 | 1276 | 0 | 0 |
| kept | 0 | 666 | 0 | 0 |
| kept_plant_ignore | 1 | 613 | 0 | 0 |
| kept_plant_wide | 1 | 568 | 0 | 0 |
| op_lint | 0 | 178 | 0 | 0 |
| play_2seeds_a | 0 | 874 | 0 | 0 |
| play_2seeds_b | 0 | 682 | 0 | 0 |
| test_db_bots | 1 | 1025 | 0 | 0 |
| test_db_judge | 1 | 101 | 0 | 0 |
| test_db_judge_live | 0 | 66 | 0 | 0 |
| test_db_kinds | 1 | 114 | 0 | 0 |
| test_db_loot_reach | 0 | 230 | 0 | 1 |
| test_db_loot_roller | 0 | 74 | 0 | 0 |
| test_db_loot_rules | 0 | 1 | 0 | 0 |
| test_db_loot_ten | 0 | 90 | 0 | 0 |
| test_db_site_after | 0 | 81 | 0 | 0 |
| test_s_site_dungeon_reach | 1 | 125 | 0 | 1 |
| test_save_behind_play | 0 | 93 | 0 | 0 |
| test_save_long_war | 0 | 598 | 0 | 1 |
| test_save_memory | 1 | 311 | 0 | 1 |
| test_save_released_formats | 0 | 89 | 0 | 0 |
| test_save_scale_recovery_and_migration | 0 | 7 | 0 | 0 |
| test_site_dungeon_plan | 1 | 478 | 0 | 0 |
| test_site_dungeon_story | 0 | 95 | 0 | 0 |
| test_site_presets | 0 | 406 | 0 | 0 |
| test_site_puzzles | 1 | 178 | 0 | 0 |
| test_site_secrets | 0 | 91 | 0 | 0 |
| test_valley_site_dungeon_mount | 0 | 269 | 0 | 3 |

All 27 rows whole: `RES_1223_113102_dungeons_rows.md` (GT8 may push only RES_*.md files, so not in rows/*.jsonl; every line is one row).

**BASE_build_beast_nest** (rc=0, 73 s)
```
SUMMARY: 4/4 PASS, 0 FAIL
```

**BASE_test_db_bots** (rc=0, 613 s)
```
SUMMARY: 21/21 PASS, 0 FAIL (554152 ms)
```

**BASE_test_db_kinds** (rc=0, 84 s)
```
SUMMARY: 21/21 PASS, 0 FAIL
```

**BASE_test_s_site_dungeon_reach** (rc=0, 185 s)
```
SUMMARY: 6/6 PASS, 0 FAIL
```

**BASE_test_save_memory** (rc=0, 278 s)
```
```

**BASE_test_site_dungeon_plan** (rc=0, 342 s)
```
SUMMARY: 109/109 PASS, 0 FAIL
```

**NEWER_0e2da5ad_test_db_kinds** (rc=1, 133 s)
```
  [FAIL] [K0] 25 kinds; the twelve new ones have entrance, mood, puzzles, programme, text, real species; size text clean -- 25 kinds, missing ["den:rules"]
  [FAIL] [K2] dens at tier 1 only, 2-3 rooms on one level, no stair, lint clean; tiers read as named bands -- 97 dens, bad ["cave s1: 5 rooms 1 levels [\"DEN_TOO_BIG:5 rooms, 1 levels\"]", "cave s3: 5 rooms 1 levels [\"DEN_TOO_BIG:5 rooms, 1 levels\"]"], above tier 1 0, bands ["hold", "hold", "delve", "delve", "deep_delve", "deep_delve"]
  [FAIL] [K4:crypt] 30 seeds x tiers 1-6 lint clean, every room of its own levels has one of its purposes -- ["DEN_TOO_BIG:6 rooms, 1 levels"]
  [FAIL] [K4:beast_nest] 30 seeds x tiers 1-6 lint clean, every room of its own levels has one of its purposes -- ["DEN_TOO_BIG:6 rooms, 1 levels"]
  [FAIL] [K4:oubliette] 30 seeds x tiers 1-6 lint clean, every room of its own levels has one of its purposes -- ["DEN_TOO_BIG:6 rooms, 1 levels"]
  [FAIL] [K4:smugglers_cove] 30 seeds x tiers 1-6 lint clean, every room of its own levels has one of its purposes -- ["DEN_TOO_BIG:5 rooms, 1 levels"]
  [FAIL] [K4:cult_shrine] 30 seeds x tiers 1-6 lint clean, every room of its own levels has one of its purposes -- ["DEN_TOO_BIG:6 rooms, 1 levels"]
SUMMARY: 14/21 PASS, 7 FAIL
```

**NEWER_0e2da5ad_test_s_site_dungeon_reach** (rc=1, 177 s)
```
  [FAIL] SR3 3 of 4 clues, notes and marks prompt and are read into the save (3 prompted)
SUMMARY: 6/7 PASS, 1 FAIL
(tail)
     not read: lore:lore:0 (nearest s|clue:clue:sec0:plan)
  [FAIL] SR3 3 of 4 clues, notes and marks prompt and are read into the save (3 prompted)
  [PASS] SR4 puzzle pz0 (counterweight_scales) gives to 4 presses of the interact key; what it guarded (reward) is given
  [PASS] SR5 the save round-trips clues read and puzzles solved
  [PASS] SR5 a save without them keeps the old shape
SUMMARY: 6/7 PASS, 1 FAIL
WARNING: 122 ObjectDB instances were leaked at exit (run with `--verbose` for details).
   at: cleanup (core/object/object.cpp:2609)
```

**NEWER_0e2da5ad_test_site_dungeon_plan** (rc=1, 631 s)
```
  [FAIL] [K:beast_nest] 200 seeds x tiers 1-6 lint clean -- seed 1000 tier 1: ["DEN_TOO_BIG:5 rooms, 1 levels"]
  [FAIL] [K:cave] 200 seeds x tiers 1-6 lint clean -- seed 476140 tier 1: ["DEN_TOO_BIG:6 rooms, 1 levels"]
  [FAIL] [K:crypt] 200 seeds x tiers 1-6 lint clean -- seed 48514 tier 1: ["DEN_TOO_BIG:5 rooms, 1 levels"]
  [FAIL] [K:cult_shrine] 200 seeds x tiers 1-6 lint clean -- seed 1283878 tier 1: ["DEN_TOO_BIG:5 rooms, 1 levels"]
  [FAIL] [K:fey_hollow] 200 seeds x tiers 1-6 lint clean -- seed 143542 tier 1: ["DEN_TOO_BIG:6 rooms, 1 levels"]
  [FAIL] [K:ice_cavern] 200 seeds x tiers 1-6 lint clean -- seed 48514 tier 1: ["DEN_TOO_BIG:5 rooms, 1 levels"]
  [FAIL] [K:insect_hive] 200 seeds x tiers 1-6 lint clean -- seed 523654 tier 1: ["DEN_TOO_BIG:6 rooms, 1 levels"]
  [FAIL] [K:lair] 200 seeds x tiers 1-6 lint clean -- seed 143542 tier 1: ["DEN_TOO_BIG:5 rooms, 1 levels"]
  [FAIL] [K:oubliette] 200 seeds x tiers 1-6 lint clean -- seed 96028 tier 1: ["DEN_TOO_BIG:5 rooms, 1 levels"]
  [FAIL] [K:smugglers_cove] 200 seeds x tiers 1-6 lint clean -- seed 1093822 tier 1: ["DEN_TOO_BIG:6 rooms, 1 levels"]
  [FAIL] [N2] dungeon.loop_ratio sets the loops -- 4 vs 16
SUMMARY: 98/109 PASS, 11 FAIL
```

**again_test_db_bots** (rc=1, 1068 s)
```
  [FAIL] BT5 the same sample, seed and skill play the same run -- ["deaths: 2 vs 1", "downtime_h: 12.0 vs 6.0", "revisits: 11 vs 9", "blows_taken: 20 vs 19", "blows_parried: 4 vs 3", "blows_blocked: 7 vs 8", "swings: 30 vs 33", "swing_hits: 30 vs 33"]
SUMMARY: 20/21 PASS, 1 FAIL (1031421 ms)
(tail)
| cave | den | 1 | expert | yes | 1.0 | 0 | 0 | 3/3 | 0 (0) | 0/3 | 0 | 0/0/0 of 0 | yes/yes | 1 + 4 | 0 |
| cave | hold | 1 | novice | yes | 3.4 | 1 | 0 | 4/3 | 0 (0) | 16/8 | 1 | 0/0/0 of 0 | yes/yes | 1 + 10 | 0 |
| cave | hold | 1 | steady | yes | 4.1 | 0 | 0 | 7/3 | 0 (0) | 11/10 | 1 | 1/0/0 of 1 | yes/yes | 0 + 11 | 0 |
| cave | hold | 1 | expert | yes | 4.4 | 0 | 0 | 3/3 | 0 (0) | 11/10 | 1 | 1/0/0 of 1 | yes/yes | 0 + 11 | 0 |
  [PASS] BT4 every run's progress is the save's own (over the CommandBus) -- []
  [FAIL] BT5 the same sample, seed and skill play the same run -- ["deaths: 2 vs 1", "downtime_h: 12.0 vs 6.0", "revisits: 11 vs 9", "blows_taken: 20 vs 19", "blows_parried: 4 vs 3", "blows_blocked: 7 vs 8", "swings: 30 vs 33", "swing_hits: 30 vs 33"]
  [PASS] BT6 every delve setting is a parameter the bots read (4)
SUMMARY: 20/21 PASS, 1 FAIL (1031421 ms)
```

**again_test_save_memory** (rc=0, 303 s)
```
```

**build_a** (rc=1, 1528 s)
```
  [FAIL] [W:beast_nest] 4 seeds, 10 levels walk clean (styles { "den": 10 }) -- seed 8919 tier 2 L0: ["UNREACHABLE_LINK:K00@(381, 36, 416)", "STAIR_TOP_UNREACHABLE:K00:up"]
SUMMARY: 51/52 PASS, 1 FAIL
(tail)
  [PASS] [X:ice_cavern] fast flood agrees with DungeonWalkability._WalkGrid on reached rooms (level 0) -- whole-volume 11000 ms (146508 cells) vs fast 2060 ms (146495 stands)
  [PASS] [W:insect_hive] 4 seeds, 10 levels walk clean (styles { "burrow": 9, "terraced": 1 }) -- build mean 8844 ms max 15879, walk mean 3095 ms max 4666, 36.5 s wall
  [PASS] [O:insect_hive] every pack placed reachable in its room (or the nearest standable one), deterministic -- 124 bodies, 0 spilled to a neighbouring room, 0 trimmed in tight rooms, occupants mean 1598 ms
  [PASS] [D:insect_hive] same plan same voxel_hash, next seed differs -- 6336e16ac3e2 / 715da4e0dd3b
  [PASS] [X:insect_hive] fast flood agrees with DungeonWalkability._WalkGrid on reached rooms (level 0) -- whole-volume 17177 ms (179471 cells) vs fast 2919 ms (179471 stands)
levels built and walked: 130
time 1498.3 s
SUMMARY: 51/52 PASS, 1 FAIL
```

**build_b** (rc=0, 1322 s)
```
SUMMARY: 48/48 PASS, 0 FAIL
```

**content_12seeds** (rc=1, 224 s)
```
  [FAIL] SC1 2100 of 2100 plans fall short
  [FAIL] SC2 6 hand-made; borrowed_supper (hold): own 0 of 1; widows_light (hold): own 0 of 1; house_that_counts (hold): own 0 of 1; last_shift (hold): own 0 of 1; tower_downward (hold): own 0 of 1; drowned_choir (hold): own 0 of 1
SUMMARY test_site_content: 1 passed, 2 failed
27 rows
```

**data_tools** (rc=1, 1254 s)
```
15 passed in 2.74s
28 passed in 1.28s
321 passed in 3.25s
39 passed in 0.87s
19 passed in 0.62s
25 passed in 0.42s
21 passed in 0.61s
3 passed in 0.09s
48 passed, 1 skipped in 11.95s
17 passed in 0.21s
23 passed, 1 skipped in 10.34s
50 passed in 41.57s
18 passed in 0.15s
19 passed in 0.25s
20 passed in 0.37s
10 passed in 0.13s
30 passed in 117.63s (0:01:57)
11 passed in 1.21s
19 passed in 0.09s
5 passed in 0.04s
14 passed in 0.38s
18 passed in 117.44s (0:01:57)
22 passed in 0.36s
27 passed in 12.46s
15 passed in 0.24s
14 passed in 0.72s
14 passed in 0.92s
12 passed in 9.59s
407 passed in 48.11s
11 passed in 0.12s
14 passed in 18.88s
11 passed in 0.10s
24 passed in 13.52s
78 passed in 18.79s
54 passed in 4.80s
31 passed in 6.59s
16 passed in 2.65s
128 passed in 1.74s
1 failed, 175 passed in 185.87s (0:03:05)
-- FAIL: mod_lint tests (186 s)
8 passed in 0.17s
3 passed in 0.03s
11 passed in 2.85s
5 passed in 0.79s
== summary (98/99 passed, 1253 s, reports in /tmp/data_tools_ci.8UiqP0)
```

**entrance_0** (rc=0, 1371 s)
```
SUMMARY: 9 passed, 0 failed (103317 ms)
SUMMARY: 9 passed, 0 failed (93450 ms)
SUMMARY: 9 passed, 0 failed (119741 ms)
SUMMARY: 9 passed, 0 failed (145777 ms)
SUMMARY: 9 passed, 0 failed (142783 ms)
SUMMARY: 9 passed, 0 failed (83708 ms)
SUMMARY: 9 passed, 0 failed (129232 ms)
SUMMARY: 9 passed, 0 failed (112495 ms)
SUMMARY: 9 passed, 0 failed (125090 ms)
```

**entrance_1** (rc=0, 1354 s)
```
SUMMARY: 9 passed, 0 failed (165957 ms)
SUMMARY: 9 passed, 0 failed (122092 ms)
SUMMARY: 9 passed, 0 failed (146441 ms)
SUMMARY: 9 passed, 0 failed (89194 ms)
SUMMARY: 9 passed, 0 failed (75120 ms)
SUMMARY: 9 passed, 0 failed (153872 ms)
SUMMARY: 9 passed, 0 failed (85805 ms)
SUMMARY: 9 passed, 0 failed (126850 ms)
SUMMARY: 9 passed, 0 failed (99226 ms)
```

**entrance_2** (rc=0, 1276 s)
```
SUMMARY: 9 passed, 0 failed (103636 ms)
SUMMARY: 9 passed, 0 failed (89506 ms)
SUMMARY: 9 passed, 0 failed (123620 ms)
SUMMARY: 9 passed, 0 failed (90940 ms)
SUMMARY: 9 passed, 0 failed (195366 ms)
SUMMARY: 9 passed, 0 failed (365925 ms)
SUMMARY: 9 passed, 0 failed (87890 ms)
```

**kept** (rc=0, 666 s)
```
SUMMARY test_site_kept: 8 passed, 0 failed
```

**kept_plant_ignore** (rc=1, 613 s)
```
  [FAIL] KE3 the mine is that of the playtest: false (today's would be another: true); the barrow never entered is today's: true
  [FAIL] KE3 it mounts; 0 of 5 rooms stand where they stood; the walk finds []
  [FAIL] KE4 the save has the plan (0 letters), and it is the one he gets
  [FAIL] KE5 the catacomb entered today is the same under another planner: false
SUMMARY test_site_kept: 4 passed, 4 failed
```

**kept_plant_wide** (rc=1, 568 s)
```
  [FAIL] KE6 270 levels, 52 with a fault: cave 1 0 L0 ["UNREACHABLE_ROOM:L0R02", "UNREACHABLE_HERO_ROOM:(322, 40, 76)", "UNREACHABLE_LINK:K01@(322, 40, 76)", "UNREACHABLE_POINT:boss@(322, 42, 76)", "UNREACHABLE_POI; cave 2 0 L0 ["UNREACHABLE_ROOM:L0R02", "UNREACHABLE_HERO_ROOM:(323, 40, 74)", "UNREACHABLE_LINK:K01@(323, 40, 74)", "STAIR_TOP_UNREACHABLE:L0E01:s1"]; cave 2 1 L0 ["UNREACHABLE_ROOM:L0R02", "UNREACHABLE_ROOM:L0R03", "UNREACHABLE_ROOM:L0R04", "UNREACHABLE_HERO_ROOM:(134, 40, 81)", "UNREACHABLE_LINK:K01@(193, 40, 81)", "UNR; cave 2 1 L1 ["UNREACHABLE_ROOM:L1R02", "UNREACHABLE_ROOM:L1R03", "UNREACHABLE_ROOM:L1R04", "UNREACHABLE_HERO_ROOM:(73, 24, 194)", "UNREACHABLE_LINK:K02@(73, 24, 194)", "UNR; cave 3 0 L1 ["UNREACHABLE_ROOM:L1R07", "UNREACHABLE_POINT:reward:3@(78, 24, 78)", "STAIR_FOOT_UNREACHABLE:L1E05:s1"]; cave 3 0 L2 ["UNREACHABLE_ROOM:L2R01", "UNREACHABLE_ROOM:L2R02", "UNREACHABLE_ROOM:L2R03", "UNREACHABLE_ROOM:L2R04", "UNREACHABLE_ROOM:L2R05", "UNREACHABLE_HERO_ROOM:(73, 2
SUMMARY test_site_kept: 7 passed, 1 failed
(tail)
  [PASS] KE2 75 plans, the largest 9642 letters in the save; not the same: []
  [FAIL] KE6 270 levels, 52 with a fault: cave 1 0 L0 ["UNREACHABLE_ROOM:L0R02", "UNREACHABLE_HERO_ROOM:(322, 40, 76)", "UNREACHABLE_LINK:K01@(322, 40, 76)", "UNREACHABLE_POINT:boss@(322, 42, 76)", "UNREACHABLE_POI; cave 2 0 L0 ["UNREACHABLE_ROOM:L0R02", "UNREACHABLE_HERO_ROOM:(323, 40, 74)", "UNREA
  [PASS] KE3 the mine is that of the playtest: true (today's would be another: true); the barrow never entered is today's: true
  [PASS] KE3 it mounts; 5 of 5 rooms stand where they stood; the walk finds []
  [PASS] KE3 lock lock0 is open, the chest of L0R03 empty, of the pack of 2 that fell nobody stands again (5 stand, 5 due); open: ["lock:lock0"]
  [PASS] KE4 the save has the plan (3214 letters), and it is the one he gets
  [PASS] KE5 the catacomb entered today is the same under another planner: true
SUMMARY test_site_kept: 7 passed, 1 failed
```

**op_lint** (rc=0, 178 s)
```
```

**play_2seeds_a** (rc=0, 874 s)
```
SUMMARY: 15/15 PASS, 0 FAIL
```

**play_2seeds_b** (rc=0, 682 s)
```
SUMMARY: 14/14 PASS, 0 FAIL
```

**test_db_bots** (rc=1, 1025 s)
```
  [FAIL] BT5 the same sample, seed and skill play the same run -- ["minutes: 2.2 vs 2.3", "blows_taken: 22 vs 23", "blows_parried: 4 vs 3", "blows_blocked: 2 vs 3", "swings: 28 vs 31", "swing_hits: 28 vs 31"]
SUMMARY: 20/21 PASS, 1 FAIL (970217 ms)
(tail)
| cave | den | 1 | expert | yes | 2.0 | 0 | 0 | 3/3 | 0 (0) | 1/5 | 0 | 1/0/0 of 1 | yes/yes | 1 + 7 | 0 |
| cave | hold | 1 | novice | yes | 3.4 | 1 | 0 | 4/3 | 0 (0) | 16/8 | 1 | 0/0/0 of 0 | yes/yes | 1 + 10 | 0 |
| cave | hold | 1 | steady | yes | 4.1 | 0 | 0 | 7/3 | 0 (0) | 11/10 | 1 | 1/0/0 of 1 | yes/yes | 0 + 11 | 0 |
| cave | hold | 1 | expert | yes | 4.4 | 0 | 0 | 3/3 | 0 (0) | 11/10 | 1 | 1/0/0 of 1 | yes/yes | 0 + 11 | 0 |
  [PASS] BT4 every run's progress is the save's own (over the CommandBus) -- []
  [FAIL] BT5 the same sample, seed and skill play the same run -- ["minutes: 2.2 vs 2.3", "blows_taken: 22 vs 23", "blows_parried: 4 vs 3", "blows_blocked: 2 vs 3", "swings: 28 vs 31", "swing_hits: 28 vs 31"]
  [PASS] BT6 every delve setting is a parameter the bots read (4)
SUMMARY: 20/21 PASS, 1 FAIL (970217 ms)
```

**test_db_judge** (rc=1, 101 s)
```
  [FAIL] [J1b] every judged plan lints clean -- ["barrow t1 s3 [\"DEN_TOO_BIG:5 rooms, 1 levels\"]", "barrow t1 s5 [\"DEN_TOO_BIG:6 rooms, 1 levels\"]", "beast_nest t1 s2 [\"DEN_TOO_BIG:6 rooms, 1 levels\"]", "beast_nest t1 s3 [\"DEN_TOO_BIG:5 rooms, 1 levels\"]"]
test_db_judge: 11 passed, 1 failed
(tail)
  [PASS] [J3] no two kinds more alike than 0.50, nor than 0.60 in shape, dwellers, hazards and puzzles (most alike: 0.40 barrow~haunted_manor) -- []
  [PASS] [F1] a kind with no way out after the boss fails the check on every seed (6/6)
  [PASS] [F2] a way out that is only S's one-way door far from the boss fails WAY_OUT_LONG
  [PASS] [F3] a plan whose boss offers no such ending fails NO_CHOICE
  [PASS] [F4] a copy of the barrow with every room renamed is flagged alike (1.00)
  [PASS] [F4b] the same copy given another boss, moment, choice and way out is still flagged by its built parts (score 0.50, built 1.00)
  [PASS] [F5] a roost whose boss is a lich fails NOT_OWN_BOSS
test_db_judge: 11 passed, 1 failed
```

**test_db_judge_live** (rc=0, 66 s)
```
test_db_judge_live: 6 passed, 0 failed
```

**test_db_kinds** (rc=1, 114 s)
```
  [FAIL] [K0] 25 kinds; the twelve new ones have entrance, mood, puzzles, programme, text, real species; size text clean -- 25 kinds, missing ["den:rules"]
  [FAIL] [K2] dens at tier 1 only, 2-3 rooms on one level, no stair, lint clean; tiers read as named bands -- 97 dens, bad ["cave s1: 5 rooms 1 levels [\"DEN_TOO_BIG:5 rooms, 1 levels\"]", "cave s3: 5 rooms 1 levels [\"DEN_TOO_BIG:5 rooms, 1 levels\"]"], above tier 1 0, bands ["hold", "hold", "delve", "delve", "deep_delve", "deep_delve"]
  [FAIL] [K4:crypt] 30 seeds x tiers 1-6 lint clean, every room of its own levels has one of its purposes -- ["DEN_TOO_BIG:6 rooms, 1 levels"]
  [FAIL] [K4:beast_nest] 30 seeds x tiers 1-6 lint clean, every room of its own levels has one of its purposes -- ["DEN_TOO_BIG:6 rooms, 1 levels"]
  [FAIL] [K4:oubliette] 30 seeds x tiers 1-6 lint clean, every room of its own levels has one of its purposes -- ["DEN_TOO_BIG:6 rooms, 1 levels"]
  [FAIL] [K4:smugglers_cove] 30 seeds x tiers 1-6 lint clean, every room of its own levels has one of its purposes -- ["DEN_TOO_BIG:5 rooms, 1 levels"]
  [FAIL] [K4:cult_shrine] 30 seeds x tiers 1-6 lint clean, every room of its own levels has one of its purposes -- ["DEN_TOO_BIG:6 rooms, 1 levels"]
SUMMARY: 14/21 PASS, 7 FAIL
```

**test_db_loot_reach** (rc=0, 230 s)
```
SUMMARY: 8/8 PASS, 0 FAIL
```

**test_db_loot_roller** (rc=0, 74 s)
```
SUMMARY: 15/15 PASS, 0 FAIL
```

**test_db_loot_rules** (rc=0, 1 s)
```
SUMMARY: 15/15 PASS, 0 FAIL
```

**test_db_loot_ten** (rc=0, 90 s)
```
SUMMARY: 7/7 PASS, 0 FAIL
```

**test_db_site_after** (rc=0, 81 s)
```
DB_SITE_AFTER_SUMMARY: passed=36 failed=0 total=36
```

**test_s_site_dungeon_reach** (rc=1, 125 s)
```
  [FAIL] SR3 3 of 4 clues, notes and marks prompt and are read into the save (3 prompted)
SUMMARY: 6/7 PASS, 1 FAIL
(tail)
     not read: lore:lore:0 (nearest s|clue:clue:sec0:plan)
  [FAIL] SR3 3 of 4 clues, notes and marks prompt and are read into the save (3 prompted)
  [PASS] SR4 puzzle pz0 (counterweight_scales) gives to 4 presses of the interact key; what it guarded (reward) is given
  [PASS] SR5 the save round-trips clues read and puzzles solved
  [PASS] SR5 a save without them keeps the old shape
SUMMARY: 6/7 PASS, 1 FAIL
WARNING: 122 ObjectDB instances were leaked at exit (run with `--verbose` for details).
   at: cleanup (core/object/object.cpp:2609)
```

**test_save_behind_play** (rc=0, 93 s)
```
```

**test_save_long_war** (rc=0, 598 s)
```
```

**test_save_memory** (rc=1, 311 s)
```
FAIL M2 ten saves (10 written, 4 of 4 files whole): the autosaves add 7.0 MB (at most 8), all together 44.7 (at most 40): interval +1.7, travel +1.8, rest +5.7, interval +5.8, travel +5.9, interval +5.9, rest +7.0, quick +24.4, quick +18.8, quick +44.7
SAVE MEMORY: FAIL (5/6)
(tail)
FAIL M2 ten saves (10 written, 4 of 4 files whole): the autosaves add 7.0 MB (at most 8), all together 44.7 (at most 40): interval +1.7, travel +1.8, rest +5.7, interval +5.8, travel +5.9, interval +5.9, rest +7.0, quick +24.4, quick +18.8, quick +44.7
ok   M3 the last result knows the header and the parts, not the contents; 11 files checked are remembered in 208 KB
ok   M4 a whole, a cut, a bent and an empty file: the light check says what the full one says (4 of 4)
ok   M5 planted: one save kept decoded by its reader and its memo is 105.6 MB, which M2 would not pass
ok   M6 after F9 nothing of the world before it is left; planted, a call that keeps its Chronicle is seen [[true, 0], [true, 1]]
SAVE MEMORY: FAIL (5/6)
WARNING: 122 ObjectDB instances were leaked at exit (run with `--verbose` for details).
   at: cleanup (core/object/object.cpp:2609)
```

**test_save_released_formats** (rc=0, 89 s)
```
RELEASED_SAVE_FORMATS_SUMMARY: passed=50 failed=0
```

**test_save_scale_recovery_and_migration** (rc=0, 7 s)
```
```

**test_site_dungeon_plan** (rc=1, 478 s)
```
  [FAIL] [K:beast_nest] 200 seeds x tiers 1-6 lint clean -- seed 1000 tier 1: ["DEN_TOO_BIG:5 rooms, 1 levels"]
  [FAIL] [K:cave] 200 seeds x tiers 1-6 lint clean -- seed 476140 tier 1: ["DEN_TOO_BIG:6 rooms, 1 levels"]
  [FAIL] [K:crypt] 200 seeds x tiers 1-6 lint clean -- seed 48514 tier 1: ["DEN_TOO_BIG:5 rooms, 1 levels"]
  [FAIL] [K:cult_shrine] 200 seeds x tiers 1-6 lint clean -- seed 1283878 tier 1: ["DEN_TOO_BIG:5 rooms, 1 levels"]
  [FAIL] [K:fey_hollow] 200 seeds x tiers 1-6 lint clean -- seed 143542 tier 1: ["DEN_TOO_BIG:6 rooms, 1 levels"]
  [FAIL] [K:ice_cavern] 200 seeds x tiers 1-6 lint clean -- seed 48514 tier 1: ["DEN_TOO_BIG:5 rooms, 1 levels"]
  [FAIL] [K:insect_hive] 200 seeds x tiers 1-6 lint clean -- seed 523654 tier 1: ["DEN_TOO_BIG:6 rooms, 1 levels"]
  [FAIL] [K:lair] 200 seeds x tiers 1-6 lint clean -- seed 143542 tier 1: ["DEN_TOO_BIG:5 rooms, 1 levels"]
  [FAIL] [K:oubliette] 200 seeds x tiers 1-6 lint clean -- seed 96028 tier 1: ["DEN_TOO_BIG:5 rooms, 1 levels"]
  [FAIL] [K:smugglers_cove] 200 seeds x tiers 1-6 lint clean -- seed 1093822 tier 1: ["DEN_TOO_BIG:6 rooms, 1 levels"]
  [FAIL] [N2] dungeon.loop_ratio sets the loops -- 4 vs 16
SUMMARY: 98/109 PASS, 11 FAIL
```

**test_site_dungeon_story** (rc=0, 95 s)
```
SUMMARY: 112/112 PASS, 0 FAIL
```

**test_site_presets** (rc=0, 406 s)
```
SUMMARY: 65/65 PASS, 0 FAIL, 358.5 s
```

**test_site_puzzles** (rc=1, 178 s)
```
  [FAIL] [T1] runtime under 90 s -- 128546 ms
=== 22 passed, 1 failed ===
(tail)
  [PASS] [A6] reset returns the start state (no softlock)
  [PASS] [F1] planted: an unsolvable mirror grid is rejected -- ["SOLUTION_FAILS:t_beam:logic", "UNSOLVABLE:t_beam", "LOGIC_UNSOLVABLE:t_beam"]
  [PASS] [F2] planted: a clue behind its own puzzle is rejected (the honest one passes) -- L0R01 behind L0R02: ["CLUE_BEHIND_PUZZLE:t_seal:L0R01"]
  [PASS] [F3] planted: a main-way puzzle without another way is rejected -- ["SPINE_NO_ALT:t_plates"]
  [PASS] [F4] planted: a puzzle whose only skips need an item is rejected -- ["NO_SKIP:t_beam"]
  sample: The ancestors' niches | grade 2 | room L0R06 | clue in L2R02: An inscription: 'Seorric, child of Eachann, laid beside the one who bore them.' | clue in L0R05: An inscription: 'Ciaread, child of Somhairle, laid beside the one who bore them.' | clue in L2R02: An inscription: 'Eachann, child 
  [FAIL] [T1] runtime under 90 s -- 128546 ms
=== 22 passed, 1 failed ===
```

**test_site_secrets** (rc=0, 91 s)
```
=== SITE SECRETS: 84 passed, 0 failed (38399 ms) ===
```

**test_valley_site_dungeon_mount** (rc=0, 269 s)
```
SUMMARY: 22/22 PASS, 0 FAIL
```

No test_site_moments and no suite named for the site save on this branch (test_site_kept covers it); blueprint_lint and save_audit are gates of data_tools. test_site_dungeon_play with `--seeds 2` (8 seeds need some two hours here); build by kinds in two parts, entrance by id in three, both at their own seeds.

**test_site_content SC1, SC2 (first part):** 2100 of 2100 plans fall short, by size: den own 300; hold own 600, ways 13, hidden 7; delve own 600, families 398, riddles 350, hidden 1; deep_delve own 600, families 269, riddles 150, hidden 6. Every plan lacks `own`, which fits `ThemeData: no dungeons/own.json for theme 'fantasy'` (DB's half). So without DB's half the shortfalls that remain are riddles and families in delves and deep delves, and a few ways and hidden. SC2: all six hand-made ones lack only own (0 of 1). SC3 green.

**test_site_kept: 8 of 8 green.** Both plants are caught as asked: ignore KE3 (twice), KE4, KE5; wide KE6 (52 of 270 levels).

**test_site_puzzles T1** (runtime under 90 s; 128.5 s here with four jobs beside on 4 cores): a clock, no verdict. Everything else in that suite is green.

**test_site_dungeon_plan: 11 of 109 red.** Ten kinds have tier 1 dens of 5 or 6 rooms on one level, more than the size allows (DEN_TOO_BIG; the first bad seed of each stands below), where the test wants none in 200 seeds. **N2:** with `dungeon.loop_ratio` 0 a catacomb now has 4 loops, not 0. Likely cause, from the diff only: site_layouts adds ways round whatever the ratio says, and in a den it does so with a room more than `rooms[1]`. If the floor of ways is meant to outrank the knob, N2 must say so; the dens break their own lint. Being run for comparison: claude/one 022f03905 (BASE_) and this branch's newer 0e2da5ade (NEWER_), which draws small sites more often.

**test_db_kinds: 7 of 21 red,** six of them (K2, five K4) the same too big dens; K0: size text missing for "den:rules", so the den's rule in site_rules.json and its text no longer agree. **test_s_site_dungeon_reach SR3:** 3 of 4 clues, notes and marks prompt and are read. Both being run on claude/one (BASE_) and on 0e2da5ade (NEWER_).

test_db_kinds is 21 of 21 on the base: the reds are this branch's. **test_db_judge J1b** is red for the same dens.

**Compared:** claude/one 022f03905 has all three green (test_site_dungeon_plan 109 of 109, test_db_kinds 21 of 21, test_s_site_dungeon_reach 6 of 6). So every one of these reds is this branch's. The newer 0e2da5ade has the same reds in all three (11, 7 and SR3): drawing small sites more often does not mend the dens.

**test_save_memory M2:** after ten saves 44.7 MB more are held, the bound is 40; the autosaves stay inside theirs (7.0 of 8). Memory measured under load; run again (again_) and on claude/one (BASE_) before a verdict. op_lint: 0 open operators.

**test_db_bots BT5:** the same seed and skill did not play the same run (28 against 31 swings, 2.2 against 2.3 min). It was green on prod-moments-one 92923f95 here this morning; run again (again_test_db_bots).

**data_tools 1 gate red: mod_lint tests** (the new tables were not in the pack registry). Green on the newer 0e2da5ade, see RES_1223_115310.

**test_save_memory: no fault.** Run again with less beside it M2 is green, and so is the base; 44.7 MB was the loaded box.

**From here on the parts not yet begun (build, play, entrance, again_test_db_bots) run on the newest head, a6cbcbc2** of this branch; all rows without NEWER_/BASE_ above them are of 9d3e7139.

**test_db_bots BT5 is red a second time, on a6cbcbc2** (deaths 2 against 1, revisits 11 against 9, swings 30 against 33): the same sample, seed and skill do not play the same run. On prod-moments-one 92923f95 and prod-puzzles-by-hand 8ecc7f9d the suite is green on this box under the same load, so it looks like this branch: something in the plan, or in what is made from it, is not the same the second time in one process. claude/one 022f0390 runs next (BASE_).

**BT5 is this branch's:** claude/one 022f0390 has test_db_bots 21 of 21 here.

**test_site_dungeon_build on a6cbcbc2: 99 of 100; red is beast_nest,** seed 8919, tier 2, level 0: link K00 at (381, 36, 416) and the top of its stair out of reach. That one kind runs on claude/one too (BASE_). test_site_dungeon_play green (29, `--seeds 2`).

beast_nest builds clean on claude/one (4 of 4), so that stair is this branch's as well. test_site_dungeon_entrance: all 25 entrances green. The missed note (SR3 of test_s_site_dungeon_reach, red at 9d3e7139 and 0e2da5ade) runs once more on a6cbcbc2.


