# Result 1225_163004_perf-orphans-lb3_gt5 (final, 16:51 UTC, by GT5; 2 of 2)
- taken by GT5, 2026-12-25 16:38 UTC
- branch: claude/prod-perf-orphans @ 200a665c; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, up to 2 other jobs beside

| suite | verdict | seconds | peak GB | SCRIPT ERROR | orphan/leak lines |
|---|---|---|---|---|---|
| test_region_left_behind__planted | **red** (exit 1) | 163 | 5.7 | 0 | 2 |
| test_region_left_behind | PASS | 535 | 5.7 | 0 | 0 |



### test_region_left_behind__planted: failing lines
```
FAIL LB3 closed over them: nothing is left behind  [4: ["MeshInstance3D ", "Node3D ", "MeshInstance3D ", "Node3D "]]
REGION LEFT BEHIND: FAIL (1)
```

## Notes
- The planted run is red as it MUST be (line 9 of the test: 'LB3 must fail, on every machine'): exactly LB3's 'closed over them: nothing is left behind' failed, with the 4 nodes left; its other rows are ok. So the planted fault is caught here. The run without the fault has its own row.
