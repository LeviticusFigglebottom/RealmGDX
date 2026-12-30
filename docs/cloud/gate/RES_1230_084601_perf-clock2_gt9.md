# Result 1230_084601_perf-clock2_gt9 (complete, by GT9)
- branch: claude/prod-perf-r29d @ 2201f305; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **4 pass, 0 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 1

**Taken by GT9, 08:47 UTC: test_quick_save_behind_play, test_quickload_lets_go, test_pages_after_load, test_dg_alive_walls_e2e.** What is not named here is free.
**All four green on 2201f305f5** (test_quick_save_behind_play had the box nearly alone, 8.7 GB). test_dg_alive_walls_e2e's HITCH row, over by a hair on another commit (8199 us of 8000), holds here.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_quick_save_behind_play | 2201f305 | pass | 602 | 8.7 | 0 |
| test_quickload_lets_go | 2201f305 | pass | 309 | 5.1 | 0 |
| test_pages_after_load | 2201f305 | pass | 233 | 5.0 | 0 |
| test_dg_alive_walls_e2e | 2201f305 | pass | 207 | 5.4 | 0 |

