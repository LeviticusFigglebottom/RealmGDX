# Result 1225_051929_perf-ring3_gt9 (part, 1 to come, by GT9)
- branch: claude/prod-perf-ring @ ae86ecad; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **1 pass, 1 red, 1 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 1

**Taken by GT9, 05:20 UTC: test_region_far, test_region_safety, test_wild_places_change.** What is not named here is free.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_region_far | ae86ecad | pass | 401 | 6.1 | 0 |
| test_region_safety | ae86ecad | **FAIL** rc=1 | 424 | 4.7 | 0 |

**test_region_safety** @ ae86ecad (rc=1, 424 s)
```
FAIL R1 the loading card came up 796 ms into the 5416 ms hold and is gone once he is set down
REGION SAFETY: FAILED (89 passed, 1 failed)
```
