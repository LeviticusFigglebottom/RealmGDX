# Result 0101_134733_interface-py1-p4_gt9 (part, 1 to come, by GT9)
- branch: claude/prod-interface-p4 @ 5d29774c; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **0 pass, 1 red, 1 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

**Taken by GT9, 13:50 UTC: test_pad_first_hour, on the branch's newest commit 5d29774c, which holds the one asked for (77eb6704).**

**The stall rows are red as on 00abe216, H06 twice and H07 three times.** At stall 4 X is pressed, `_stall` finds neither the card nor the new window (`_trade_window()`), goes on, and he cannot move any more. So something has him, and it is not what the test looks for; I had taken it for the stall's window without proof. A probe prints what stands on the screen after that X (test_pad_first_hour_gt9, below). H12 (the road question) and H09 (the horse) are green here; H11 is 1.7 m off, the old row that cloud-z-p4 has mended (6cde182c).

**Certain by the code: `_trade_window()` can never find the window.** It asks `find_children("*", "TradeWindow")`, but `TradeWindow` is only a local constant in valley_gear.gd; trade_window.gd has no `class_name`. Its parent class is `ExchangeWindow`, and that is a CanvasLayer, no Control, so the cast to Control would give null too. Cure: look for "ExchangeWindow", take it as a CanvasLayer and ask `visible`. Whether it is this window that stands there, the probe says.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_pad_first_hour | 5d29774c | **FAIL** rc=6 | 562 | 5.9 | 0 |

**test_pad_first_hour** @ 5d29774c (rc=6, 562 s)
```
  FAIL [H06] RB + L3 opens the wait card -- 
  FAIL [H06] steered by the sticks to a kept stall, X opens its card and the pad buys -- 
  FAIL [H07] RT strikes (simple style) -- IDLE
  FAIL [H07] RB + RT swings a heavy blow -- state IDLE heavy false
  FAIL [H07] LT raises the guard -- IDLE
  FAIL [H11] LB + Menu quick loads it: the hero is back where he was saved (walked 2.8 m on, 1.7 m off after the load; 'Journey restored.') -- 
```
