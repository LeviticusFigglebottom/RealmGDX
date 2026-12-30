# Result 1230_131428_perf-wake6_gt5 (partial, 13:35 UTC, by GT5; 3 of 5)
- taken by GT5, 2026-12-30 13:15 UTC
- branch: claude/prod-perf-wake @ a644a4cf; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, up to 2 other jobs beside

| suite | verdict | seconds | peak GB | SCRIPT ERROR | orphan/leak lines |
|---|---|---|---|---|---|
| test_every_script_loads | PASS | 174 | 3.0 | 0 | 0 |
| test_defeat_frame | PASS | 239 | 4.6 | 0 | 1 |
| test_sleep_frame | **red** (exit 1) | 277 | 4.5 | 0 | 1 |

Still to come: test_sleep_frame_on_base, test_sleep_frame_again

### test_sleep_frame: failing lines
```
FAIL SF1 sleeps and a wait behind the card leave the world the single call leaves  [3: { "hash": "0xa4780baddcf317ef", "tick": 2879640, "purse": 609, "people": 4294678942, "rests": 3, "hp": 100.0 } WANT { "hash": "0x467ae27a7a4bd623", "tick": 2879640, "purse": 609, "people": 4294678942, "rests": 3, "hp": 100.0 }]
FAIL SF1b and the same save, section by section  [3:PLYR/0/road_life]
```

## Notes
- GT4 and GT8 already have it red on 86ae5988.
