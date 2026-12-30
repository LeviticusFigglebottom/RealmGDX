# Result 1230_143042_creatures_gt6 (part, 2 to come, by GT6)
- branch: claude/prod-creatures-b12-lords @ 16ed80e5; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **0 pass, 1 red, 2 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

taken by GT6: suites test_lord_bodies, test_lord_roofs, test_db_bosses_unit, 14:30 UTC. **What is not named here is free.**

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_lord_bodies | 16ed80e5 | **FAIL** rc=1 | 74 | 3.3 | 0 |

**test_lord_bodies** @ 16ed80e5 (rc=1, 74 s)
```
  [FAIL] EVENT :: a clip his hall calls for never counts into how tall he is - 22 lords []
SUMMARY 374 passed, 1 failed
```
