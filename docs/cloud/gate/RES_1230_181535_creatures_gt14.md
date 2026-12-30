# Result 1230_181535_creatures_gt14 (complete, 18:37 UTC, by GT14)
- branch: claude/prod-creatures-measure @ 4f56ca5f2; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, each suite with its own --fixed-fps as the CI runs it, at most 3 jobs on 4 cores
- **2 pass, 1 not**; SCRIPT ERROR lines: 0; suites with orphan or leak lines: 0

- `test_wild_arts` 35 of 37: WA8, only its two planted rows ("as it was she minds him for good", "as it was she hung there"): with the fault planted the numbers are those of the good run (forgot 0.0, far 9.25, blows 0; far 56.4 at the first), so the plant changes nothing the row reads. The game's own WA8 rows are green. The lane has a newer sha (1230_183121, with GT6).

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
