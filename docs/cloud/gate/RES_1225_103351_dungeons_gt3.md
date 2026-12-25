# Result 1225_103351_dungeons_gt3 (final, 12:01 UTC, by GT3)
- branch: claude/prod-places @ f35150f82; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**test_site_puzzles_by_hand still runs (it needs more than 75 minutes here); it has two red rows so far:**
- `PH1 9801 tangles, every one has a way on -- ["s3_site_12 pz1 pressure_plates: [\"plate4\", (0.0, 0.0)] refused in "]`
- `PH6 s1_site_12 spire: 3 puzzles, 14 rooms, 7 min -- ["lock lock0", "never in L5R01"] []`: played by hand he never opens lock0 and never comes into room L5R01.
The other five suites are green.

5 pass, 1 not; SCRIPT ERROR lines 0; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_db_site_after | PASS | 48 | 2.4 | 2 |
| test_lord_halls | PASS | 741 | 3.2 | 1 |
| test_site_dungeon_build | PASS | 2587 | 4.6 | 0 |
| test_site_presets | PASS | 286 | 3.9 | 2 |
| test_site_puzzles_by_hand | **guard** | 2701 | 4.0 | 2 |
| test_wide_bodies | PASS | 687 | 3.2 | 2 |

test_site_puzzles_by_hand:
```
  [FAIL] PH1 9801 tangles, every one has a way on -- ["s3_site_12 pz1 pressure_plates: [\"plate4\", (0.0, 0.0)] refused in "]
  [FAIL] PH6 s1_site_12 spire: 3 puzzles, 14 rooms, 7 min -- ["lock lock0", "never in L5R01"] [] (49824 ms)
```
