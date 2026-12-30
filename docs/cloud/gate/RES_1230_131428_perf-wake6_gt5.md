# Result 1230_131428_perf-wake6_gt5 (partial, 13:28 UTC, by GT5; 2 of 3)
- taken by GT5, 2026-12-30 13:15 UTC
- branch: claude/prod-perf-wake @ a644a4cf; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, up to 2 other jobs beside

| suite | verdict | seconds | peak GB | SCRIPT ERROR | orphan/leak lines |
|---|---|---|---|---|---|
| test_every_script_loads | PASS | 174 | 3.0 | 0 | 0 |
| test_defeat_frame | PASS | 239 | 4.6 | 0 | 1 |

Still to come: test_sleep_frame
