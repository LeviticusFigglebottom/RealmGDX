# Result 1225_061822_perf-ring4-alone_gt9 (complete, by GT9)
- branch: claude/prod-perf-ring @ ae86ecad; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **1 pass, 0 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 1

**Taken by GT9, 06:24 UTC: it runs with nothing beside it.**

**Alone on the box test_region_safety is green, 90 of 90, in 325 s.** The red row R1 of 05:28 UTC (796 ms) was the load.
ok   R1 the loading card came up 495 ms into the 2968 ms hold and is gone once he is set down

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_region_safety (alone) | ae86ecad | pass | 325 | 4.9 | 0 |

