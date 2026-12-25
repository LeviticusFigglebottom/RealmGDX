# Result 1225_051929_perf-ring3_gt9 (complete, by GT9)
- branch: claude/prod-perf-ring @ ae86ecad; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **2 pass, 1 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 2

**Taken by GT9, 05:20 UTC: test_region_far, test_region_safety, test_wild_places_change.** What is not named here is free.

**test_region_safety, 89 of 90, the one red is the clock's:** R1, the loading card came up after 796 ms (380 to 700 allowed), with another country journey beside it on the box. Others have seen the same row at 718 to 1269 ms under load. **Alone on the box it is green (1225_061822_perf-ring4-alone_gt9).** The hold itself was 5.4 s here (14 to 19 s in the others' runs, 2.9 and 16 s in my earlier green ones).

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_region_far | ae86ecad | pass | 401 | 6.1 | 0 |
| test_region_safety | ae86ecad | **FAIL** rc=1 | 424 | 4.7 | 0 |
| test_wild_places_change | ae86ecad | pass | 717 | 4.8 | 0 |

**test_region_safety** @ ae86ecad (rc=1, 424 s)
```
FAIL R1 the loading card came up 796 ms into the 5416 ms hold and is gone once he is set down
REGION SAFETY: FAILED (89 passed, 1 failed)
```
