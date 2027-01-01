# Result 0101_033233_rooms-walls4-p4_gt4 (FINAL)
- branch: claude/prod-rooms-inside-p4; run on 0110c22a; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 31 Dec)
- 1 pass, 1 not green; SCRIPT ERROR 0

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_town_trade_rooms | - | PASS | 436 | 4.9 | 0 | - | 0110c22a |
| test_town_home_walls | - | RED (exit 1) | 359 | 4.9 | 0 | - | 0110c22a |

test_town_home_walls, the failing lines:
```
FAIL HW4 smithy: 0 squares below, 0 above, in 3 steps of 8.2 ms (the longest 8.3), an open house
```
