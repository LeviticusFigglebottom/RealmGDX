# Result 1225_064638_motion-water_gt9 (complete, by GT9)
- branch: claude/prod-motion-water @ 932b1774; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **7 pass, 0 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 4

**Taken by GT9, 06:49 UTC: test_shoulder_closed, test_shoulder_attach, test_at_ease, test_step_slopes, test_ride_pose, test_horse_ride, test_valley_saddle.** What is not named here is free.
test_every_script_loads, test_ladder_in_play and test_site_ladders are GT10's.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_shoulder_closed | 932b1774 | pass | 407 | 3.3 | 0 |
| test_shoulder_attach | 932b1774 | pass | 46 | 3.1 | 0 |
| test_at_ease [--fixed-fps 60] | 932b1774 | pass | 211 | 3.2 | 0 |
| test_step_slopes [--fixed-fps 60] | 932b1774 | pass | 312 | 3.1 | 0 |
| test_ride_pose | 932b1774 | pass | 44 | 3.0 | 0 |
| test_horse_ride | 932b1774 | pass | 79 | 3.0 | 0 |
| test_valley_saddle | 932b1774 | pass | 524 | 4.9 | 0 |

