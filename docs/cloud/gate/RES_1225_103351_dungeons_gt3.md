# Result 1225_103351_dungeons_gt3 (part, 8 to come, 12:19 UTC, by GT3)
- branch: claude/prod-places @ f35150f82; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**Still GT3's, running or waiting: test_site_puzzles_by_hand.seed_06, test_site_puzzles_by_hand.seed_07, test_site_puzzles_by_hand.seed_08, test_site_puzzles_by_hand.seed_09, test_site_puzzles_by_hand.seed_10, test_site_puzzles_by_hand.seed_11, test_site_puzzles_by_hand.seed_12, test_site_puzzles_by_hand.the_six_laid_out_by_hand.** Whoever takes one of these: name it in your RES file, and it leaves this list.

**test_site_puzzles_by_hand is too long for one run: "guard" is GT3's clock after 80 minutes, not a verdict.** It has PH1 to PH5 and PH6 for all 60 places of seeds 1 to 5; seeds 6 to 12 and the six laid out by hand run now as rows of their own (REALM_PZ_PURE=1, REALM_PZ_ONLY=s6_ ...). Red so far:
- `PH1 9801 tangles, every one has a way on -- ["s3_site_12 pz1 pressure_plates: [\"plate4\", (0.0, 0.0)] refused in "]`. The place itself was played through by hand to its end: PH6 s3_site_12 is green.
- `PH6 s1_site_12 spire: 3 puzzles, 14 rooms, 7 min -- ["lock lock0", "never in L5R01"] []`: played by hand he never opens lock0 and never comes into room L5R01.
The other five suites are green.

5 pass, 2 not; SCRIPT ERROR lines 0; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_db_site_after | PASS | 48 | 2.4 | 2 |
| test_lord_halls | PASS | 741 | 3.2 | 1 |
| test_site_dungeon_build | PASS | 2587 | 4.6 | 0 |
| test_site_presets | PASS | 286 | 3.9 | 2 |
| test_site_puzzles_by_hand | **guard** | 2701 | 4.0 | 2 |
| test_site_puzzles_by_hand.the_six_laid_out_by_hand | **red** | 849 | 3.3 | 2 |
| test_wide_bodies | PASS | 687 | 3.2 | 2 |

test_site_puzzles_by_hand:
```
  [FAIL] PH1 9801 tangles, every one has a way on -- ["s3_site_12 pz1 pressure_plates: [\"plate4\", (0.0, 0.0)] refused in "]
  [FAIL] PH6 s1_site_12 spire: 3 puzzles, 14 rooms, 7 min -- ["lock lock0", "never in L5R01"] [] (49824 ms)
```

test_site_puzzles_by_hand.the_six_laid_out_by_hand:
```
  [FAIL] PH1 9801 tangles, every one has a way on -- ["s3_site_12 pz1 pressure_plates: [\"plate4\", (0.0, 0.0)] refused in "]
SUMMARY: 22/23 PASS, 1 FAIL
```
