# Result 1230_181535_creatures_gt14 (part, 1 to come, 18:36 UTC, by GT14)
- branch: claude/prod-creatures-measure @ 4f56ca5f2; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, each suite with its own --fixed-fps as the CI runs it, at most 3 jobs on 4 cores
- **2 pass, 1 not**; SCRIPT ERROR lines: 0; suites with orphan or leak lines: 0

**Taken by GT14, still to come:** test_wild_arts (again, alone). What is not named is free.

| suite | commit | verdict | exit | seconds | peak MB | SCRIPT ERROR | leak lines | beside at start |
|---|---|---|---|---|---|---|---|---|
| test_wild_arts | 4f56ca5f | **red** | 1 | 64 | 3170 | 0 | 0 | 1 |
| test_measure_fight_d | 4f56ca5f | pass | 0 | 284 | 4622 | 0 | 0 | 1 |
| test_db_bosses_unit | 4f56ca5f | pass | 0 | 60 | 3158 | 0 | 0 | 1 |

test_wild_arts  (4f56ca5f):
```
FAIL WA8 planted: as it was she minds him for good from the edge of her ground { &"forgot": 0.0, &"far": 56.4235877990723, &"blows": 0 }
FAIL WA8 planted: as it was she hung there { &"forgot": 0.0, &"far": 9.25019073486328, &"blows": 0 }
WILD ARTS: FAILED (35 passed, 2 failed)
```
