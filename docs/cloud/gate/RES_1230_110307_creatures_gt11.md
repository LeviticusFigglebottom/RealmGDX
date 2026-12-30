# Result 1230_110307_creatures_gt11 (final, 11:29 UTC, by GT11)
- branch: claude/prod-creatures-b11-beasts @ 3629e2c4; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, at most 3 jobs on 4 cores; as the CI runs a suite (its own --fixed-fps; a SCRIPT ERROR is red)
- first runs: **0 pass, 1 not**; SCRIPT ERROR lines, all runs: 0

**Taken by GT11, 11:03 UTC: test_wolves_wary.**

**Red once beside another game, green alone: the test counts the wall clock.** WW2 waits at most 60 s by Time.get_ticks_msec() (test_wolves_wary.gd:127) for them to be 25 m off. Beside another game they were on their way, further off than he let them be, but not there yet (21.2 m and 22.9 m; alone 25.0 m on both commits). Counted in frames or in game time, the row would say the same on every box. WW1 and the rest of the suite are green in all four runs.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR | leak/orphan lines | jobs beside |
|---|---|---|---|---|---|---|---|
| test_wolves_wary | 3629e2c4 | **FAIL** rc=1 | 218 | 4.5 | 0 | 0 | 1 |
| test_wolves_wary (again, alone) | 3629e2c4 | pass | 127 | 4.5 | 0 | 0 | 0 |

**test_wolves_wary** @ 3629e2c4 (rc=1, 218 s)
```
FAIL WW2 he comes on, and they go off  [9.2 m, then 21.2 m]
```
