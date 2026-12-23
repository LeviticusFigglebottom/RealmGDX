# Result 1223_114906_perf-sweep-batch3 (partial, 12:00 UTC, by GT5; 1 of 4)
- taken by GT5, 2026-12-23 11:49 UTC
- branch: claude/pc-one-batch3 @ f4168316; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, up to 2 other jobs beside

| suite | verdict | seconds | peak GB | SCRIPT ERROR | orphan/leak lines |
|---|---|---|---|---|---|
| test_region_sweep | **red** (exit 1) | 399 | 3.8 | 0 | 0 |

Still to come: test_region_sweep_alone, test_region_sweep_on_022f03905, test_region_sweep_on_9f1d60db6

### test_region_sweep: 1 lines
```
ok   static memory is back where it began: 2130 MB before, 2637 MB at the peak of the sweep, 2168 MB after
```

### test_region_sweep: failing lines
```
FAIL east to west (2120 m in 64 s): the ground under the focus was live at every one of 321 looks (47 misses) and so was the ground 250 m ahead (159 misses)
FAIL corner to corner (2998 m in 91 s): the ground under the focus was live at every one of 452 looks (3 misses) and so was the ground 250 m ahead (152 misses)
REGION SWEEP: 2 FAILED
```
