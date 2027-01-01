# Result 0101_134733_interface-py1-p4_gt9 (FINAL, complete, by GT9)
- branch: claude/prod-interface-p4 @ 5d29774c; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **0 pass, 1 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

**Taken by GT9, 13:50 UTC: test_pad_first_hour, on the branch's newest commit 5d29774c, which holds the one asked for (77eb6704).**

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
