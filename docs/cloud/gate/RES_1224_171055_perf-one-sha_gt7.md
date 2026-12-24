# RES 1224_171055_perf-one-sha_gt7
- **FINAL**, GT7, 2026-12-24 23:38 UTC. claude/prod-perf-arrive 118f6fbcc. **Taken by GT7, 19:10 UTC: test_region_far, test_region_sweep.** What is not named here is not mine.
- Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME per run, up to 3 jobs beside; extensions built from the branch's own sources.
- **1 green, 1 red.** SCRIPT ERROR lines: 0. Orphan or leak lines: 0 suites.

- `test_region_sweep`, first run, two jobs beside: 37 of 450 looks found no ground 250 m ahead on the fast diagonal (never under the focus), and the third ride left 6.85 MB more than the second. The first of the two is a matter of threads and may be load; it runs again alone.
- Alone it is green: 0 misses, the third ride +0.27 MB. The first run's red was load.

## Red
- `test_region_sweep` rc 1, 704 s, 0 SCRIPT ERROR, peak 3262 MB, 2 beside at start
    - FAIL corner to corner (2998 m in 91 s): the ground under the focus was live at every one of 450 looks (0 misses) and so was the ground 250 m ahead (37 misses)
    - FAIL three rides leave 1472.4, 1474.3 and 1481.1 MB: the third +6.85 MB over the second
    - REGION SWEEP: 2 FAILED
- `test_region_sweep` rc 0, 633 s, 0 SCRIPT ERROR, peak 3391 MB, alone **green this time**

## Green
| suite | commit | verdict | s | peak GB | orphan or leak lines |
|---|---|---|---|---|---|
| test_region_far | 118f6fbcc | pass | 300 | 4.5 | 0 |
