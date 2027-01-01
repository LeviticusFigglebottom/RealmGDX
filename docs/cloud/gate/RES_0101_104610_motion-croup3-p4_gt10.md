# Result 0101_104610_motion-croup3-p4_gt10 (part, 3 to come, by GT10)
- branch: claude/prod-motion-croup-p4 @ 053d3d8a; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **6 suites green, 0 red at the first run, 3 runs to come** (repeats and base runs are not counted); SCRIPT ERROR lines: 0; leak or orphan lines: 0

**Taken by GT10, 10:47 UTC: test_cloak_rider, test_cloak_under_board, test_roll_cloak, test_cloak_statures, test_gear_on_back, test_arms_worn, test_shoulder_closed, test_rider, test_every_script_loads.** What is not named here is free.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_cloak_rider [--fixed-fps 60] | 053d3d8a | pass | 44 | 3.6 | 0 |
| test_roll_cloak | 053d3d8a | pass | 60 | 3.7 | 0 |
| test_cloak_statures [--fixed-fps 60] | 053d3d8a | pass | 84 | 3.9 | 0 |
| test_gear_on_back [--fixed-fps 60] | 053d3d8a | pass | 56 | 3.6 | 0 |
| test_arms_worn [--fixed-fps 60] | 053d3d8a | pass | 38 | 3.7 | 0 |
| test_every_script_loads | 053d3d8a | pass | 122 | 3.6 | 0 |

