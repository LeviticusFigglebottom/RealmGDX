# Result 1230_181535_creatures_gt14 (complete, 19:06 UTC, by GT14)
- branch: claude/prod-creatures-measure @ 4f56ca5f2; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, each suite with its own --fixed-fps as the CI runs it, at most 3 jobs on 4 cores
- **2 pass, 1 not**; SCRIPT ERROR lines: 0; suites with orphan or leak lines: 0

- `test_wild_arts` 35 of 37: WA8, only its two planted rows ("as it was she minds him for good", "as it was she hung there"): with the fault planted the numbers are those of the good run (forgot 0.0, far 9.25, blows 0; far 56.4 at the first), so the plant changes nothing the row reads. The game's own WA8 rows are green. The lane has a newer sha (1230_183121, with GT6).
- **`test_measure_fight_d` stands as a pass because it leaves with exit 0, but it prints 3 lines that begin with FAIL** (the lane knows whether that is meant for a measurement; the CI would call it green). Its lines, cut at 600 letters:
```
FAIL MEASURE wild:vrykolakas new: { "win": 8 } | win of 1 12s hp67 hit6 took1 swings5; win of 1 10s hp68 hit6 took1 swings5; win of 1 10s hp42 hit6 took2 swings5; win of 1 8s hp41 hit6 took2 swings3; win of 1 8s hp69 hit6 took1 swings4; win of 1 8s hp68 hit6 took1 swings4; win of 1 8s hp44 hit6 took2 swings3; win of 1 8s hp16 hit6 took3 swings3
FAIL MEASURE wild:vrykolakas careless: { "loss": 8 } | loss of 1 8s hp0 hit4 took2 swings3; loss of 1 8s hp0 hit5 took2 swings3; loss of 1 8s hp0 hit4 took2 swings3; loss of 1 8s hp0 hit5 took2 swings3; loss of 1 7s hp0 hit5 took2 swings3; loss of 1 7s hp0 hit5 took2 swings3; loss of 1 8s hp0 hit5 took2 swings3; loss of 1 8s hp0 hit4 took2 swings3
FAIL MEASURE wild:vrykolakas skilled: { "win": 8 } | win of 1 10s hp97 hit5 took0 swings4; win of 1 8s hp100 hit3 took0 swings3; win of 1 9s hp99 hit4 took0 swings3; win of 1 13s hp71 hit5 took1 swings5; win of 1 8s hp71 hit5 took1 swings3; win of 1 10s hp99 hit5 took0 swings4; win of 1 9s hp99 hit4 took0 swings3; win of 1 8s hp100 hit3 took0 swings3
```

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
