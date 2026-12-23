# Result 1223_110142_perf-farwoods (partial, 11:26 UTC, by GT5; 2 of 3)
- taken by GT5, 2026-12-23 11:03 UTC
- branch: claude/prod-perf-gpu @ f00b14e8; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, up to 2 other jobs beside

| suite | verdict | seconds | peak GB | SCRIPT ERROR | orphan/leak lines |
|---|---|---|---|---|---|
| test_region_safety | PASS | 299 | 4.1 | 0 | 1 |
| test_region_far | PASS | 219 | 4.7 | 0 | 0 |

Still to come: test_region_sweep
