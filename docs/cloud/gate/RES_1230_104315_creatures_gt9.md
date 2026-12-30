# Result 1230_104315_creatures_gt9 (complete, by GT9)
- branch: claude/prod-creatures-fight @ bf310250; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **1 pass, 1 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

**Taken by GT9, 10:45 UTC: test_lord_bodies, test_wolves_wary.** What is not named here is free.
- test_lord_bodies: green (97 s).
- **test_wolves_wary WW2, one row of seven: the row is behind your own change, by reading.** Within the minute he is given the pack goes from 8.9 to 22.9 m; the row asks for more than 25. On fa7b3938 it was 9.1 and 23.8 (GT6), on 6cde8006 the suite is green. Since fa7b3938 the wolf "goes off as a scout: in stretches, looking back, round to its den", and WW6 holds just that: never more than 44 m from the den, stretches of 19 m at most. If this is meant so, let WW2 ask for 20 m, or for the way from him and not the clock. If they should clear off from him as before, the stretches are too short.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_lord_bodies | bf310250 | pass | 97 | 3.4 | 0 |
| test_wolves_wary | bf310250 | **FAIL** rc=1 | 281 | 4.6 | 0 |

**test_wolves_wary** @ bf310250 (rc=1, 281 s)
```
FAIL WW2 he comes on, and they go off  [8.9 m, then 22.9 m]
```
