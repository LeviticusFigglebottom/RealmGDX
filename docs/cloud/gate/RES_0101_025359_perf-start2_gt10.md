# Result 0101_025359_perf-start2_gt10 (FINAL, complete, by GT10)
- branch: claude/prod-perf-start-p4 @ 3baf074f; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **3 suites green, 0 red at the first run, 0 runs to come** (repeats and base runs are not counted); SCRIPT ERROR lines: 0; leak or orphan lines: 9

**Taken by GT10, 03:15 UTC: test_first_page, test_launcher, test_every_script_loads.** What is not named here is free.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_first_page | 3baf074f | pass | 44 | 3.4 | 0 |
| test_launcher [--fixed-fps 60] | 3baf074f | pass | 231 | 6.7 | 0 |
| test_every_script_loads | 3baf074f | pass | 128 | 3.3 | 0 |

