# Result 1230_131428_perf-wake6_gt5 (final, 13:39 UTC, by GT5; 4 of 3)
- taken by GT5, 2026-12-30 13:15 UTC
- branch: claude/prod-perf-wake @ a644a4cf; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, up to 2 other jobs beside

| suite | verdict | seconds | peak GB | SCRIPT ERROR | orphan/leak lines |
|---|---|---|---|---|---|
| test_every_script_loads | PASS | 174 | 3.0 | 0 | 0 |
| test_defeat_frame | PASS | 239 | 4.6 | 0 | 1 |
| test_sleep_frame | **red** (exit 1) | 277 | 4.5 | 0 | 1 |
| test_sleep_frame_again | **red** (exit 1) | 277 | 4.4 | 0 | 1 |

Nothing to come here.

### test_sleep_frame: failing lines
```
FAIL SF1 sleeps and a wait behind the card leave the world the single call leaves  [3: { "hash": "0xa4780baddcf317ef", "tick": 2879640, "purse": 609, "people": 4294678942, "rests": 3, "hp": 100.0 } WANT { "hash": "0x467ae27a7a4bd623", "tick": 2879640, "purse": 609, "people": 4294678942, "rests": 3, "hp": 100.0 }]
FAIL SF1b and the same save, section by section  [3:PLYR/0/road_life]
```

### test_sleep_frame_again: failing lines
```
FAIL SF1b and the same save, section by section  [3:PLYR/0/road_life]
FAIL SF3 no frame of the sleep, the wake, its save or the wait over 100 ms  [sleep 107 ms, wait 53 ms]
```

## Notes
- GT4 and GT8 already have it red on 86ae5988.
- **test_sleep_frame SF1/SF1b: OLD, by chance, not of this commit.** Red here with 0xa4780baddcf317ef against 0x467ae27a7a4bd623; GT4 has the very same two hashes on 86ae5988 and on 6cde8006, there in either order (RES_1229_222413_lead-core), and GT8 has it red on 86ae5988 and green on a second run of perf-wake1. The section named is PLYR/0/road_life here and with GT8, spell_craft with GT4: a night's sleep ends in one of two states. It runs once more here.
- GT4 and GT8 already have it red on 86ae5988.
- The rerun is part of 1230_133408_perf-sleepab, taken by GT5.
