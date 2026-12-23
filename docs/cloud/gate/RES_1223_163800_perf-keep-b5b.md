# Result 1223_163800_perf-keep-b5b (final, 17:12 UTC, by GT5; 3 of 3)
- taken by GT5, 2026-12-23 16:38 UTC
- branch: claude/prod-perf-keep @ 3bc13753; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, up to 2 other jobs beside

| suite | verdict | seconds | peak GB | SCRIPT ERROR | orphan/leak lines |
|---|---|---|---|---|---|
| test_region_sweep | PASS | 777 | 3.4 | 0 | 0 |
| test_way_floor | PASS | 157 | 2.7 | 0 | 0 |
| test_finished_houses | PASS | 70 | 2.4 | 0 | 0 |



### test_region_sweep: 4 lines
```
ok   east to west (2120 m in 64 s): the ground under the focus was live at every one of 321 looks (0 misses) and so was the ground 250 m ahead (0 misses)
ok   corner to corner (2998 m in 91 s): the ground under the focus was live at every one of 454 looks (0 misses) and so was the ground 250 m ahead (0 misses)
ok   static memory is back where it began: 1302 MB before, 1896 MB at the peak of the sweep, 1365 MB after; without what is made once +42 MB
     block job on a worker: median 369 ms, slowest 1475 ms
```

## Notes
- test_region_sweep green: 1302 / 1896 / 1365 MB, +42 without what is made once; no look without ground.
