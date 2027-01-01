# Result 0101_073156_interface-pb1-p4_gt10 (FINAL, complete, by GT10)
- branch: claude/prod-interface-p4 @ 30aaab58; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **5 suites green, 2 red at the first run, 0 runs to come** (repeats and base runs are not counted); SCRIPT ERROR lines: 2; leak or orphan lines: 0

2 name(s) not on the commit asked, not run.

**Taken by GT10, 07:39 UTC: test_every_script_loads, test_stall_window, test_trade_window, test_counter_deal, test_goal_plate, test_hurt_and_fight, test_troll_signs, test_settings_window, test_journal_screen.** What is not named here is free.
test_journal_screen: no such suite on this commit. test_stall_window: one SCRIPT ERROR (reads 'shop' of a freed object), red twice. test_troll_signs TS4 (the roof's line stands 0.03 s) red twice.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_every_script_loads | 30aaab58 | pass | 130 | 3.7 | 0 |
| test_stall_window | 30aaab58 | **FAIL** rc=6 | 126 | 4.8 | 1 |
| test_trade_window | 30aaab58 | pass | 52 | 3.7 | 0 |
| test_counter_deal | 30aaab58 | pass | 44 | 3.6 | 0 |
| test_goal_plate | 30aaab58 | pass | 42 | 3.7 | 0 |
| test_hurt_and_fight | 30aaab58 | pass | 108 | 4.9 | 0 |
| test_troll_signs | 30aaab58 | **FAIL** rc=1 | 214 | 4.2 | 0 |
| test_settings_window | 30aaab58 | **NOT RUN** | 0 |  | 0 |
| test_journal_screen | 30aaab58 | **NOT RUN** | 0 |  | 0 |
| test_stall_window (once more) | 30aaab58 | **FAIL** rc=6 | 145 | 4.8 | 1 |
| test_troll_signs (once more) | 30aaab58 | **FAIL** rc=1 | 233 | 4.1 | 0 |

**test_stall_window** @ 30aaab58 (rc=6, 126 s)
```
  FAIL: SW10 no search and no order over 19 lines
  FAIL: SW11 and every button in it [&"@Button@2742", &"@Button@2743", &"@Button@2744", &"@Button@2745"]
  FAIL: SW11 the last line, framed, stands whole in the list: [P: (82.0, 283.0), S: (362.0, 82.0)] in [P: (82.0, 146.0), S: (372.0, 209.0)], turned 499 of 708.0, page 209.0
  FAIL: SW11 and every button in it [&"@Button@2888"]
SCRIPT ERROR: Invalid access to property or key 'shop' on a base object of type 'previously freed'.
  FAIL: SW14 what an old journey sold here lies at the first stall he comes to: { "ok": false, "error": "That has another\'s mark on it. Take it away." }
  FAIL: SW14 what he sells to one, the next keeper knows nothing of: { "ok": false, "error": "That has another\'s mark on it. Take it away." }
```

**test_troll_signs** @ 30aaab58 (rc=1, 214 s)
```
  [FAIL] TS4 each stands long enough to be read -- ["The roof over it comes loose!: 0.03 s"]
SUMMARY: 14/15 PASS, 1 FAIL
```

**test_settings_window** @ 30aaab58 (rc=-2, 0 s)
```
no such suite on this commit
```

**test_journal_screen** @ 30aaab58 (rc=-2, 0 s)
```
no such suite on this commit
```

**test_stall_window (once more)** @ 30aaab58 (rc=6, 145 s)
```
  FAIL: SW10 no search and no order over 19 lines
  FAIL: SW11 and every button in it [&"@Button@2753", &"@Button@2754", &"@Button@2755", &"@Button@2756"]
  FAIL: SW11 the last line, framed, stands whole in the list: [P: (82.0, 283.0), S: (362.0, 82.0)] in [P: (82.0, 146.0), S: (372.0, 209.0)], turned 499 of 708.0, page 209.0
  FAIL: SW11 and every button in it [&"@Button@2888"]
SCRIPT ERROR: Invalid access to property or key 'shop' on a base object of type 'previously freed'.
  FAIL: SW14 what an old journey sold here lies at the first stall he comes to: { "ok": false, "error": "That has another\'s mark on it. Take it away." }
  FAIL: SW14 what he sells to one, the next keeper knows nothing of: { "ok": false, "error": "That has another\'s mark on it. Take it away." }
```

**test_troll_signs (once more)** @ 30aaab58 (rc=1, 233 s)
```
  [FAIL] TS4 each stands long enough to be read -- ["The roof over it comes loose!: 0.03 s"]
SUMMARY: 14/15 PASS, 1 FAIL
```
