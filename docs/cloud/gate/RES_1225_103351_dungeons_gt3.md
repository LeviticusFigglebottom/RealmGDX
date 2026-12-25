# Result 1225_103351_dungeons_gt3 (part, 1 to come, 14:46 UTC, by GT3)
- branch: claude/prod-places @ f35150f82; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**Still GT3's, running or waiting: test_site_puzzles_by_hand.PH6_seeds_9_10.** Whoever takes one of these: name it in your RES file, and it leaves this list.

**test_site_puzzles_by_hand is too long for one run: "guard" is GT3's clock after 80 minutes, not a verdict.** It has PH1 to PH5 and PH6 for all 60 places of seeds 1 to 5; seeds 6 to 12 and the six laid out by hand run as rows of their own, only PH6 (a copy of the test without PH1 to PH5). Red so far:
- `PH1 9801 tangles, every one has a way on -- ["s3_site_12 pz1 pressure_plates: [\"plate4\", (0.0, 0.0)] refused in "]`. The place itself was played through by hand to its end: PH6 s3_site_12 is green.
- `PH6 s1_site_12 spire: 3 puzzles, 14 rooms, 7 min -- ["lock lock0", "never in L5R01"] []`: played by hand he never opens lock0 and never comes into room L5R01.
The other five suites are green.

From a run stopped on the way (its room went to a request for batch 9), so not in the rows of seed 6 below:
- `[PASS] PH6 s6_site_1 barrow: 2 puzzles, 13 rooms, 4 min -- []  (55984 ms)`
- `[PASS] PH6 s6_site_2 crypt: 2 puzzles, 14 rooms, 5 min -- []  (44165 ms)`

8 pass, 1 not; SCRIPT ERROR lines 0; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_db_site_after | PASS | 48 | 2.4 | 2 |
| test_lord_halls | PASS | 741 | 3.2 | 1 |
| test_site_dungeon_build | PASS | 2587 | 4.6 | 0 |
| test_site_presets | PASS | 286 | 3.9 | 2 |
| test_site_puzzles_by_hand | **guard** | 2701 | 4.0 | 2 |
| test_site_puzzles_by_hand.PH6_laid_out_by_hand_and_seed_6 | PASS | 1396 | 3.4 | 1 |
| test_site_puzzles_by_hand.PH6_seeds_11_12 | PASS | 2045 | 3.6 | 2 |
| test_site_puzzles_by_hand.PH6_seeds_7_8 | PASS | 2014 | 3.7 | 2 |
| test_wide_bodies | PASS | 687 | 3.2 | 2 |

test_site_puzzles_by_hand:
```
  [FAIL] PH1 9801 tangles, every one has a way on -- ["s3_site_12 pz1 pressure_plates: [\"plate4\", (0.0, 0.0)] refused in "]
  [FAIL] PH6 s1_site_12 spire: 3 puzzles, 14 rooms, 7 min -- ["lock lock0", "never in L5R01"] [] (49824 ms)
```
