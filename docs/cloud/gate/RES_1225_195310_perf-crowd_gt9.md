# Result 1225_195310_perf-crowd_gt9 (complete, by GT9)
- branch: claude/prod-perf-crowd @ d7d150ee; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **7 pass, 2 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 4

**Taken by GT9, 20:02 UTC: test_band_asks, test_crowd_leaves, test_every_script_loads, test_n_band_e2e, test_n_city_day, test_n_villages_e2e, test_settlement_people.** What is not named here is free.
Both --planted runs too.

The --planted runs (test_crowd_leaves CR1, test_band_asks) are meant to be red: the planted fault is caught. The plain runs are in the table.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_band_asks | d7d150ee | pass | 40 | 3.2 | 0 |
| test_crowd_leaves | d7d150ee | pass | 62 | 3.2 | 0 |
| test_every_script_loads | d7d150ee | pass | 135 | 3.2 | 0 |
| test_n_band_e2e | d7d150ee | pass | 347 | 4.6 | 0 |
| test_n_city_day | d7d150ee | pass | 80 | 3.2 | 0 |
| test_n_villages_e2e | d7d150ee | pass | 239 | 4.8 | 0 |
| test_settlement_people | d7d150ee | pass | 52 | 3.2 | 0 |
| test_crowd_leaves -- --planted | d7d150ee | **FAIL** rc=1 | 64 | 3.2 | 0 |
| test_band_asks -- --planted | d7d150ee | **FAIL** rc=1 | 42 | 3.2 | 0 |

**test_crowd_leaves -- --planted** @ d7d150ee (rc=1, 64 s)
```
FAIL CR1 nobody waits for a worker of a town he leaves ["wake_task: 500 ms, awake false", "lay_task: 500 ms, awake false", "door_task: 501 ms, awake false"]
CROWD LEAVES: FAIL
```

**test_band_asks -- --planted** @ d7d150ee (rc=1, 42 s)
```
FAIL BA1 nobody with him, no card: asked 160 times
BAND ASKS: FAIL
```
