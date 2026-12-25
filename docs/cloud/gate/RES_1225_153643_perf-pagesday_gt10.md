# Result 1225_153643_perf-pagesday_gt10 (part, 2 to come, by GT10)
- branch: claude/prod-perf-pagesday @ f695b909; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **3 pass, 0 red, 2 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 1

**Taken by GT10, 15:40 UTC, whole, five runs.** An import comes first.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_every_script_loads | f695b909 | pass | 110 | 3.2 | 0 |
| test_pages_new_day | f695b909 | pass | 126 | 4.3 | 0 |
| test_ten_screens_host [--fixed-fps 30] | f695b909 | pass | 50 | 3.2 | 0 |

