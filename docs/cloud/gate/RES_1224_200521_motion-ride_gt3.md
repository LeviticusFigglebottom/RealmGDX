# Result 1224_200521_motion-ride_gt3 (final, 20:25 UTC, by GT3)
- branch: claude/prod-motion-ride @ 595082623; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

Suites whose head asks for --fixed-fps 60 are run with it.

5 pass, 0 not; SCRIPT ERROR lines 0; leaks at exit: test_horse_river

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_horse_gaits | PASS | 9 | 0.3 | 2 |
| test_horse_ride | PASS | 57 | 2.3 | 3 |
| test_horse_river | PASS | 275 | 3.7 | 3 |
| test_ride_pose | PASS | 7 | 0.3 | 3 |
| test_saddle_fight | PASS | 86 | 2.3 | 3 |
