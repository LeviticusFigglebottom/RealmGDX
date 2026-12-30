# Result 1230_093908_creatures_gt11 (part, 1 to come, 09:54 UTC, by GT11)
- branch: claude/prod-creatures-fight @ 29e5fedb; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, at most 3 jobs on 4 cores; as the CI runs a suite (its own --fixed-fps; a SCRIPT ERROR is red)
- first runs: **0 pass, 2 not**; SCRIPT ERROR lines, all runs: 0

Taken by GT11: both suites.

Still to come: test_db_lord_event (again, alone)

| suite | commit | verdict | s | peak GB | SCRIPT ERROR | leak/orphan lines | jobs beside |
|---|---|---|---|---|---|---|---|
| test_db_lord_roost | 29e5fedb | **FAIL** rc=1 | 202 | 3.7 | 0 | 0 | 0 |
| test_db_lord_event | 29e5fedb | **FAIL** rc=1 | 600 | 3.7 | 0 | 0 | 1 |
| test_db_lord_roost (again, alone) | 29e5fedb | **FAIL** rc=1 | 203 | 3.7 | 0 | 0 | 0 |

**test_db_lord_roost** @ 29e5fedb (rc=1, 202 s)
```
  [FAIL] RO7 three hits in the air bring it down, and it lies open -- ground, 2.8 s
SUMMARY: 16/17 PASS, 1 FAIL
```

**test_db_lord_event** @ 29e5fedb (rc=1, 600 s)
```
  [FAIL] LE22 followed at the end of his last part he comes again with the pillar, twice; planted, he goes round before the man -- [2, 2]
  [FAIL] LE21 at the last of his health he does not run; planted with a beast's heart he does -- [false, false]
SUMMARY: 41/43 PASS, 2 FAIL
```

**test_db_lord_roost (again, alone)** @ 29e5fedb (rc=1, 203 s)
```
  [FAIL] RO7 three hits in the air bring it down, and it lies open -- ground, 2.8 s
SUMMARY: 16/17 PASS, 1 FAIL
```
