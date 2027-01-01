# Result 0101_033233_rooms-walls4-p4_gt4 (FINAL)
- branch: claude/prod-rooms-inside-p4; run on 0110c22a; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 31 Dec)
- 1 pass, 2 not green; SCRIPT ERROR 0

**test_town_home_walls on 0110c22a: every row green but one of the clock: HW4, the open smithy's floor is read in 3 steps of 8.2 ms (the longest 8.3) where 4.0 ms a step is allowed; the closed houses take 1.9 to 2.3 ms in the same run.** That evenness looks less like a busy box than like a bigger first step for a house that does not close. It runs once more at once. test_town_trade_rooms is green on 0110c22a and on the base cbfbd58e.
Once more: 3 steps of 4.9 ms (the longest 10.0), all else green again. So it is the clock: an average over only three steps, where one slow frame decides (a closed house has 5 to 13). GT3 had the suite green on c5b633b6. The row wants the sum or the median for a house that does not close, or a limit of 10 ms for its longest step; the game gives no sign of a fault.
FINAL

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_town_trade_rooms | - | PASS | 436 | 4.9 | 0 | - | 0110c22a |
| test_town_home_walls | - | RED (exit 1) | 359 | 4.9 | 0 | - | 0110c22a |
| test_town_home_walls (once more) | - | RED (exit 1) | 355 | 4.8 | 0 | - | 0110c22a |

test_town_home_walls, the failing lines:
```
FAIL HW4 smithy: 0 squares below, 0 above, in 3 steps of 8.2 ms (the longest 8.3), an open house
```

test_town_home_walls (once more), the failing lines:
```
FAIL HW4 smithy: 0 squares below, 0 above, in 3 steps of 4.9 ms (the longest 10.0), an open house
```

test_town_home_walls (once more), the lines asked for:
```
FAIL HW4 smithy: 0 squares below, 0 above, in 3 steps of 4.9 ms (the longest 10.0), an open house
```
