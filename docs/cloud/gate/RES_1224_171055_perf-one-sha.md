# Result 1224_171055_perf-one-sha (final, 20:53 UTC, by GT5; 8 of 8)
- taken by GT5, 2026-12-24 17:20 UTC
- branch: claude/prod-perf-arrive @ 118f6fbc; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, up to 2 other jobs beside

| suite | verdict | seconds | peak GB | SCRIPT ERROR | orphan/leak lines |
|---|---|---|---|---|---|
| test_every_script_loads | PASS | 220 | 2.1 | 0 | 0 |
| test_arrival_view | PASS | 586 | 4.6 | 0 | 0 |
| test_region_line | PASS | 1475 | 5.2 | 0 | 0 |
| test_country_holds | PASS | 719 | 5.9 | 0 | 0 |
| test_region_sweep | **red** (exit 1) | 909 | 3.2 | 0 | 0 |
| caches | PASS | 333 | 3.3 | 0 | 0 |
| test_region_far | PASS | 592 | 4.4 | 0 | 0 |
| test_region_pages | PASS | 692 | 3.3 | 0 | 1 |



### test_region_sweep: failing lines
```
FAIL east to west (2120 m in 64 s): the ground under the focus was live at every one of 321 looks (0 misses) and so was the ground 250 m ahead (5 misses)
FAIL corner to corner (2998 m in 91 s): the ground under the focus was live at every one of 453 looks (0 misses) and so was the ground 250 m ahead (32 misses)
REGION SWEEP: 2 FAILED
```

## Notes
- By the new queue: GT4 and GT6 have the other suites. GT5 begins test_country_holds and test_region_sweep now; test_region_far, test_region_pages and caches follow, and are free for whoever begins them sooner (say so in your RES).
- test_region_sweep: the memory row is green (1417 MB before, 1989 MB at the peak of the sweep, 1471 MB after; without what is made once +45 MB). Red is only the ground 250 m ahead of a gallop, late in 32 of 453 and 5 of 321 looks; under his feet it was there every time. Two or three other games ran beside it on a box that is slow today, so it is most likely load: it runs once more alone.
- test_region_sweep_alone: not run any more: d21035ec (claude/prod-perf-way) has this commit in it and runs the sweep in 1224_202756_perf-way1 (GT9).
