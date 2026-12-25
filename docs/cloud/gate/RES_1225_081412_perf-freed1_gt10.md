# Result 1225_081412_perf-freed1_gt10 (complete, by GT10)
- branch: claude/prod-perf-freed @ 960e7c32; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **9 pass, 0 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

**Taken by GT10, 08:20 UTC: test_region_far, test_region_stream_cost, test_ways_ridden.** What is not named here is free.

test_ways_ridden: the whole run was killed for memory after 17 minutes, by this box and not by the suite; it goes again set by set (0 to 6).

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_region_far | 960e7c32 | pass | 297 | 5.8 | 0 |
| test_region_stream_cost | 960e7c32 | pass | 416 | 5.9 | 0 |
| test_ways_ridden -- set=0 | 960e7c32 | pass | 381 | 4.8 | 0 |
| test_ways_ridden -- set=1 | 960e7c32 | pass | 283 | 4.9 | 0 |
| test_ways_ridden -- set=2 | 960e7c32 | pass | 263 | 4.7 | 0 |
| test_ways_ridden -- set=3 | 960e7c32 | pass | 249 | 4.7 | 0 |
| test_ways_ridden -- set=4 | 960e7c32 | pass | 221 | 4.4 | 0 |
| test_ways_ridden -- set=5 | 960e7c32 | pass | 311 | 4.6 | 0 |
| test_ways_ridden -- set=6 | 960e7c32 | pass | 257 | 4.4 | 0 |

