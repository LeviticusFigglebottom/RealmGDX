# Result 1225_163004_perf-orphans-lb3_gt5 (partial, 16:47 UTC, by GT5; 1 of 2)
- taken by GT5, 2026-12-25 16:38 UTC
- branch: claude/prod-perf-orphans @ 200a665c; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, up to 2 other jobs beside

| suite | verdict | seconds | peak GB | SCRIPT ERROR | orphan/leak lines |
|---|---|---|---|---|---|
| test_region_left_behind__planted | **red** (exit 1) | 163 | 5.7 | 0 | 2 |

Still to come: test_region_left_behind

### test_region_left_behind__planted: failing lines
```
FAIL LB3 closed over them: nothing is left behind  [4: ["MeshInstance3D ", "Node3D ", "MeshInstance3D ", "Node3D "]]
REGION LEFT BEHIND: FAIL (1)
```
