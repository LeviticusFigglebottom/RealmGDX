# Result 1230_133408_perf-sleepab_gt5 (final, 13:57 UTC, by GT5; 4 of 4)
- taken by GT5, 2026-12-30 13:36 UTC
- branch: claude/prod-perf-wake @ de25f95d; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, up to 2 other jobs beside

| suite | verdict | seconds | peak GB | SCRIPT ERROR | orphan/leak lines |
|---|---|---|---|---|---|
| test_sleep_frame_run1_de25f95d | **red** (exit 1) | 260 | 4.5 | 0 | 1 |
| test_sleep_frame_run2_a644a4cf | **red** (exit 1) | 264 | 4.4 | 0 | 1 |
| test_sleep_frame_run3_de25f95d | PASS | 241 | 4.5 | 0 | 1 |
| test_sleep_frame_run4_a644a4cf | PASS | 275 | 4.5 | 0 | 1 |



### test_sleep_frame_run1_de25f95d: failing lines
```
FAIL SF1 sleeps and a wait behind the card leave the world the single call leaves  [2: { "hash": "0x9ffa421f40626469", "tick": 2878980, "purse": 609, "people": 3382736733, "rests": 3, "hp": 100.0 } WANT { "hash": "0x9ffa421f40626469", "tick": 2878980, "purse": 609, "people": 4112562445, "rests": 3, "hp": 100.0 }; 3: { "hash": "0xa4780baddcf317ef", "tick": 2879640, "purse": 609, "people": 4294678942, "rests": 3, "hp": 100.0 } WANT { "hash": "0x467ae27a7a4bd623", "tick": 2879640, "purse": 609, "people": 4294678942, "rests": 3, "hp": 100.0 }]
FAIL SF1b and the same save, section by section  [3:PLYR/0/road_life]
```

### test_sleep_frame_run2_a644a4cf: failing lines
```
FAIL SF1b and the same save, section by section  [3:PLYR/0/road_life]
FAIL SF3 no frame of the sleep, the wake, its save or the wait over 100 ms  [sleep 110 ms, wait 57 ms]
```
