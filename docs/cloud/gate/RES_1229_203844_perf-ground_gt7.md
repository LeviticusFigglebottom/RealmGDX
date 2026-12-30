# RES 1229_203844_perf-ground_gt7
- **FINAL**, GT7, 2026-12-30 12:04 UTC. claude/prod-perf-r29 bfbdeffb9. **Taken by GT7, 20:39 UTC: test_ground_shortcuts, test_horse_asks, test_horse_ride, test_horse_river_country, test_valley_mounts.** What is not named here is not mine.
- Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME per run, up to 3 jobs beside; extensions built from the branch's own sources.
- **5 green, 1 red.** SCRIPT ERROR lines: 0. Orphan or leak lines: 2 suites.

- `test_ground_shortcuts -- --planted` is red in GS3 as it should be: the plant (the river 4 m farther than it is) is caught at 12870 of 42576 points, and nothing else is touched. The plain run stands below it.

## Red
- `test_ground_shortcuts:--planted` rc 2, 92 s, 0 SCRIPT ERROR, peak 3949 MB, 1 beside at start
    - no FAIL line; last lines:
    - FAIL GS3 the water (42576 points wet): 12870 of 42576 points differ ([[(-94.5, -166.5), -inf, -1.6], [(-70.5, -166.5), -inf, -1.6], [(-94.5, -165.0), -inf, -1.6]])
    - FAIL GS3 the same within a horse's step: 6435 of 189382 points differ ([[(-94.5, -166.5), -inf, -1.6], [(-70.5, -166.5), -inf, -1.6], [(-94.5, -165.0), -inf, -1.6]])
    - ok   GS4 43629 steps on ground held for clear, 0 points in it that are not ([])
    - ok   GS5 a pit of 64 cells: 64 points lower, 0 told wrong, held for clear: false ([])
    - ok   GS6 whoever keeps a height hears of it
    - GROUND SHORTCUTS: 2 FAILED

## Green
| suite | commit | verdict | s | peak GB | orphan or leak lines |
|---|---|---|---|---|---|
| test_horse_asks | bfbdeffb9 | pass | 40 | 3.3 | 0 |
| test_ground_shortcuts | bfbdeffb9 | pass | 92 | 4.0 | 0 |
| test_horse_ride | bfbdeffb9 | pass | 46 | 3.3 | yes |
| test_horse_river_country | bfbdeffb9 | pass | 160 | 4.8 | 0 |
| test_valley_mounts | bfbdeffb9 | pass | 199 | 4.7 | yes |
