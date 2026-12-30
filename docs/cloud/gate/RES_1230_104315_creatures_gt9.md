# Result 1230_104315_creatures_gt9 (complete, by GT9)
- branch: claude/prod-creatures-fight @ bf310250; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **1 pass, 1 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

**Taken by GT9, 10:45 UTC: test_lord_bodies, test_wolves_wary.** What is not named here is free.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_lord_bodies | bf310250 | pass | 97 | 3.4 | 0 |
| test_wolves_wary | bf310250 | **FAIL** rc=1 | 281 | 4.6 | 0 |

**test_wolves_wary** @ bf310250 (rc=1, 281 s)
```
FAIL WW2 he comes on, and they go off  [8.9 m, then 22.9 m]
```
