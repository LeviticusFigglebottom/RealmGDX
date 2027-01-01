# Result 0101_125308_interface-pq1-p4_gt9 (part, 3 to come, by GT9)
- branch: claude/prod-interface-p4 @ 00abe216; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **1 pass, 1 red, 3 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

**Taken by GT9, 12:57 UTC: test_every_script_loads, test_pad_first_hour, test_sk_sheet_live, test_sk_tree_page, test_ten_screens_host.** What is not named here is free.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_every_script_loads | 00abe216 | pass | 146 | 3.7 | 0 |
| test_pad_first_hour | 00abe216 | **FAIL** rc=8 | 457 | 5.9 | 0 |

**test_pad_first_hour** @ 00abe216 (rc=8, 457 s)
```
  FAIL [H12] the road question names the pad's A (no number keys) for a pad player -- []
  FAIL [H06] RB + L3 opens the wait card -- 
  FAIL [H06] steered by the sticks to a kept stall, X opens its card and the pad buys -- 
  FAIL [H07] RT strikes (simple style) -- IDLE
  FAIL [H07] RB + RT swings a heavy blow -- state IDLE heavy false
  FAIL [H07] LT raises the guard -- IDLE
  FAIL [H09] the horse is the player's (Bramble, from the road's start) -- 
  FAIL [H11] LB + Menu quick loads it: the hero is back where he was saved (walked 0.5 m on, 1.1 m off after the load; 'Journey restored.') -- 
```
