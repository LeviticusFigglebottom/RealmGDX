# Result 1230_093908_creatures_gt11 (part, 2 to come, 09:44 UTC, by GT11)
- branch: claude/prod-creatures-fight @ 29e5fedb; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, at most 3 jobs on 4 cores; as the CI runs a suite (its own --fixed-fps; a SCRIPT ERROR is red)
- first runs: **0 pass, 1 not**; SCRIPT ERROR lines, all runs: 0

Taken by GT11: both suites.

Still to come: test_db_lord_event, test_db_lord_roost (again, alone)

| suite | commit | verdict | s | peak GB | SCRIPT ERROR | leak/orphan lines | jobs beside |
|---|---|---|---|---|---|---|---|
| test_db_lord_roost | 29e5fedb | **FAIL** rc=1 | 202 | 3.7 | 0 | 0 | 0 |

**test_db_lord_roost** @ 29e5fedb (rc=1, 202 s)
```
  [FAIL] RO7 three hits in the air bring it down, and it lies open -- ground, 2.8 s
SUMMARY: 16/17 PASS, 1 FAIL
```
