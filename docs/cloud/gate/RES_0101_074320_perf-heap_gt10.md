# Result 0101_074320_perf-heap_gt10 (FINAL, complete, by GT10)
- branch: claude/prod-perf-heap @ 6359b3e8; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **2 suites green, 0 red at the first run, 0 runs to come** (repeats and base runs are not counted); SCRIPT ERROR lines: 0; leak or orphan lines: 8

**Taken by GT10, 07:49 UTC: test_launcher, test_every_script_loads.** What is not named here is free.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_launcher [--fixed-fps 60] | 6359b3e8 | pass | 221 | 7.4 | 0 |
| test_every_script_loads | 6359b3e8 | pass | 128 | 3.7 | 0 |

