# Result 1225_110642_perf-roads1_gt4 (final)
- branch: claude/prod-perf-roads; run on 2d9c8970; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 24 Dec)
- 3 pass, 1 not green; SCRIPT ERROR 0

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_road_life_model | - | PASS | 58 | 2.9 | 0 | - | 2d9c8970 |
| test_every_script_loads | - | PASS | 147 | 2.9 | 0 | - | 2d9c8970 |
| test_road_routes | - | PASS | 4 | 0 | 0 | - | 2d9c8970 |
| test_road_life_journey | - | RED (exit 1) | 584 | 4.2 | 0 | 1427 | 2d9c8970 |

test_road_life_journey, the failing lines:
```
FAIL RJ21 a storm comes up: 476 numbers drawn in the frame that turns, 316 before it; planted, nothing drawn ahead, 0
FAIL RJ5 no body appeared in plain view near the player  [popped 1, deferred 4]
FAIL RJ8 the party stops while it is talked to  [shelter]
ROADLIFE JOURNEY: 21/24 passed
```
