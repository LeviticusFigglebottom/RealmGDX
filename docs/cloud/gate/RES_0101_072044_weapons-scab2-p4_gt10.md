# Result 0101_072044_weapons-scab2-p4_gt10 (part, 7 to come, by GT10)
- branch: claude/prod-weapons-p4 @ 277c4c8e; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **1 suites green, 0 red at the first run, 7 runs to come** (repeats and base runs are not counted); SCRIPT ERROR lines: 0; leak or orphan lines: 0

**Taken by GT10, 07:38 UTC: test_board_air, test_gear_on_back, test_arms_worn, test_ride_pose, test_at_ease, test_list_guard.** What is not named here is free.
**Taken by GT10, 07:39 UTC: probe_scabbard, table_gear_on_back.** What is not named here is free.
probe_scabbard and table_gear_on_back are measurements: their rc is no verdict.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_arms_worn [--fixed-fps 60] | 277c4c8e | pass | 40 | 3.3 | 0 |

