# Result 0101_062818_interface-stall9-p4_gt10 (FINAL, complete, by GT10)
- branch: claude/prod-interface-p4 @ 6f12a213; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **2 suites green, 1 red at the first run, 0 runs to come** (repeats and base runs are not counted); SCRIPT ERROR lines: 0; leak or orphan lines: 0

**Taken by GT10, 06:31 UTC: test_stall_window, test_trade_window, test_loot_by_hand.** What is not named here is free.
test_stall_window goes on with the newer 65c32f75ef (0101_070930_interface-pa1-p4).

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_stall_window | 6f12a213 | **FAIL** rc=1 | 138 | 4.6 | 0 |
| test_trade_window | 6f12a213 | pass | 52 | 3.4 | 0 |
| test_loot_by_hand | 6f12a213 | pass | 134 | 4.7 | 0 |

**test_stall_window** @ 6f12a213 (rc=1, 138 s)
```
  FAIL: SW11 the last line, framed, stands whole in the list: [P: (82.0, 277.0), S: (362.0, 82.0)] in [P: (82.0, 146.0), S: (372.0, 209.0)]
```
