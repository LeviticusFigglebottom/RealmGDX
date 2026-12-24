# Result 1224_024212_perf-roadside (partial, 02:48 UTC, by GT5; 2 of 6)
- taken by GT5, 2026-12-24 02:45 UTC
- branch: claude/prod-perf-roadside @ 0b864d6c; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, up to 2 other jobs beside

| suite | verdict | seconds | peak GB | SCRIPT ERROR | orphan/leak lines |
|---|---|---|---|---|---|
| test_roadside | PASS | 53 | 2.9 | 0 | 0 |
| test_no_read_back | PASS | 102 | 3.5 | 0 | 3 |

Still to come: test_region_sweep, test_every_script_loads, test_arrival_view, test_country_holds
