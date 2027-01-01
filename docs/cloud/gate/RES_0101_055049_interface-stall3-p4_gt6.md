# Result 0101_055049_interface-stall3-p4_gt6 (FINAL, complete, by GT6)
- branch: claude/prod-interface-p4 @ 3923dc4d; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **0 pass, 2 red, 0 to come**; SCRIPT ERROR lines: 4; leak or orphan lines: 0

taken by GT6: suites test_stall_window, 05:55 UTC. **What is not named here is free.**

**test_stall_window does not compile on 3923dc4d:** `finish()` is a coroutine and needs `await` (lines 68 and 135), and `ScreenWords` is not declared (72, 103): it wants `const ScreenWords := preload("res://ui/kit/screen_words.gd")`. A copy with only these lines mended runs next, so that there is an answer.

**The mended copy on 3923dc4d: 11 of 21; the reds have one root, the first of them: "with the grain framed".** He presses on the grain on the stall's card, the window opens (green), the card is put away or the frame is not, and **the frame is on another ware**: "Buy one" then costs 61 coppers, his purse goes 520, 459, 395, 331 and the grain stays 0 and the stall's 20 all the time. So each press buys something else than the grain, and SW2, SW3, SW4, SW7 follow. In the game that would mean: who presses a good on the card buys another with the next key. Green: the button's words without coin (SW5), back to the card (SW6), the other way in (SW8). stall4 (GT10) says whether it stands on the newer sha.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_stall_window | 3923dc4d | **FAIL** rc=1 | 2 | 0.0 | 4 |
| test_stall_window_gt6copy (compiles) | 3923dc4d | **FAIL** rc=10 | 118 | 4.6 | 0 |

**test_stall_window** @ 3923dc4d (rc=1, 2 s)
```
SCRIPT ERROR: Parse Error: Function "finish()" is a coroutine, so it must be called with "await".
SCRIPT ERROR: Parse Error: Identifier "ScreenWords" not declared in the current scope.
SCRIPT ERROR: Parse Error: Identifier "ScreenWords" not declared in the current scope.
SCRIPT ERROR: Parse Error: Function "finish()" is a coroutine, so it must be called with "await".
```

**test_stall_window_gt6copy (compiles)** @ 3923dc4d (rc=10, 118 s)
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
