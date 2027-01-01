# Result 0101_055948_interface-stall4-p4_gt10 (FINAL, complete, by GT10)
- branch: claude/prod-interface-p4 @ 83d69d5e; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **0 suites green, 1 red at the first run, 0 runs to come** (repeats and base runs are not counted); SCRIPT ERROR lines: 0; leak or orphan lines: 0

**Taken by GT10, 06:03 UTC: test_stall_window.** What is not named here is free.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_stall_window | 83d69d5e | **FAIL** rc=10 | 136 | 4.6 | 0 |
| test_stall_window (once more) | 83d69d5e | **FAIL** rc=10 | 138 | 4.6 | 0 |

**test_stall_window** @ 83d69d5e (rc=10, 136 s)
```
  FAIL: SW1 with the grain framed, the card put away
  FAIL: SW2 one key, one measure, 3 coins: [520, 0, 20, 1000] -> [459, 0, 20, 1061]
  FAIL: SW2 and the next press buys the next
  FAIL: SW3 three on the counter cost what the market asks for three: 10, the window 0
  FAIL: SW3 the line says what the next one costs: 63, before 63
  FAIL: SW7 planted: one coin more would not pass
  FAIL: SW3 the deal by the mouse: [459, 0, 20, 1061] -> [395, 0, 20, 1125]
  FAIL: SW4 his own grain lies on his side
  FAIL: SW4 the button says "Buy one"
  FAIL: SW4 sold one for 2: [395, 0, 20, 1125] -> [331, 0, 20, 1189]
```

**test_stall_window (once more)** @ 83d69d5e (rc=10, 138 s)
```
  FAIL: SW1 with the grain framed, the card put away
  FAIL: SW2 one key, one measure, 3 coins: [520, 0, 20, 1000] -> [459, 0, 20, 1061]
  FAIL: SW2 and the next press buys the next
  FAIL: SW3 three on the counter cost what the market asks for three: 10, the window 0
  FAIL: SW3 the line says what the next one costs: 63, before 63
  FAIL: SW7 planted: one coin more would not pass
  FAIL: SW3 the deal by the mouse: [459, 0, 20, 1061] -> [395, 0, 20, 1125]
  FAIL: SW4 his own grain lies on his side
  FAIL: SW4 the button says "Buy one"
  FAIL: SW4 sold one for 2: [395, 0, 20, 1125] -> [331, 0, 20, 1189]
```
