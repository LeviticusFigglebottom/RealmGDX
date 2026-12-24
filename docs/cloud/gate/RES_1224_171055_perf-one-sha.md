# Result 1224_171055_perf-one-sha (partial, 19:21 UTC, by GT5; 4 of 8)
- taken by GT5, 2026-12-24 17:20 UTC
- branch: claude/prod-perf-arrive @ 118f6fbc; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, up to 2 other jobs beside

| suite | verdict | seconds | peak GB | SCRIPT ERROR | orphan/leak lines |
|---|---|---|---|---|---|
| test_every_script_loads | PASS | 220 | 2.1 | 0 | 0 |
| test_arrival_view | PASS | 586 | 4.6 | 0 | 0 |
| test_region_line | PASS | 1475 | 5.2 | 0 | 0 |
| test_country_holds | PASS | 719 | 5.9 | 0 | 0 |

Still to come: test_region_sweep, test_region_far, test_region_pages, caches

## Notes
- By the new queue: GT4 and GT6 have the other suites. GT5 begins test_country_holds and test_region_sweep now; test_region_far, test_region_pages and caches follow, and are free for whoever begins them sooner (say so in your RES).
