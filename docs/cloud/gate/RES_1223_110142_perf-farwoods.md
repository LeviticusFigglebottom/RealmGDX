# Result 1223_110142_perf-farwoods (final, 11:52 UTC, by GT5; 6 of 6)
- taken by GT5, 2026-12-23 11:03 UTC
- branch: claude/prod-perf-gpu @ f00b14e8; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, up to 2 other jobs beside

| suite | verdict | seconds | peak GB | SCRIPT ERROR | orphan/leak lines |
|---|---|---|---|---|---|
| test_region_safety | PASS | 299 | 4.1 | 0 | 1 |
| test_region_far | PASS | 219 | 4.7 | 0 | 0 |
| test_region_sweep | **red** (exit 1) | 316 | 2.8 | 0 | 0 |
| test_region_sweep_again | **red** (exit 1) | 310 | 2.9 | 0 | 0 |
| test_region_sweep_on_62a8cd73 | PASS | 275 | 2.4 | 0 | 0 |
| test_region_sweep_on_5bd352fb | **red** (exit 1) | 339 | 2.9 | 0 | 0 |



### test_region_sweep: failing lines
```
FAIL static memory is back where it began: 1232 MB before, 1766 MB at the peak of the sweep, 1293 MB after
REGION SWEEP: 1 FAILED
```

### test_region_sweep_again: failing lines
```
FAIL static memory is back where it began: 1232 MB before, 1763 MB at the peak of the sweep, 1293 MB after
REGION SWEEP: 1 FAILED
```

### test_region_sweep_on_5bd352fb: failing lines
```
FAIL static memory is back where it began: 1232 MB before, 1758 MB at the peak of the sweep, 1293 MB after
REGION SWEEP: 1 FAILED
```
