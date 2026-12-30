# Result 1230_110305_creatures_gt11 (part, 1 to come, 11:12 UTC, by GT11)
- branch: claude/prod-creatures-fight @ 4dffe544; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, at most 3 jobs on 4 cores; as the CI runs a suite (its own --fixed-fps; a SCRIPT ERROR is red)
- first runs: **0 pass, 1 not**; SCRIPT ERROR lines, all runs: 0

**Taken by GT11, 11:03 UTC: test_wolves_wary.**

Still to come: test_wolves_wary (again, alone)

| suite | commit | verdict | s | peak GB | SCRIPT ERROR | leak/orphan lines | jobs beside |
|---|---|---|---|---|---|---|---|
| test_wolves_wary | 4dffe544 | **FAIL** rc=1 | 215 | 4.5 | 0 | 0 | 0 |

**test_wolves_wary** @ 4dffe544 (rc=1, 215 s)
```
FAIL WW2 he comes on, and they go off  [8.9 m, then 22.9 m]
```
