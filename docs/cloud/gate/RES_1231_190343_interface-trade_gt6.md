# Result 1231_190343_interface-trade_gt6 (part, 1 to come, by GT6)
- branch: claude/prod-interface-p4 @ 76ae232f; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **2 pass, 1 red, 1 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

taken by GT6: suites test_pointer_rule, test_trade_window, test_mouse_business, test_mouse_every_page, 19:12 UTC. **What is not named here is free.**

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_pointer_rule | 76ae232f | pass | 122 | 4.7 | 0 |
| test_trade_window | 76ae232f | pass | 48 | 3.4 | 0 |
| test_mouse_business | 76ae232f | **FAIL** rc=5 | 165 | 4.7 | 0 |

**test_mouse_business** @ 76ae232f (rc=5, 165 s)
```
  FAIL: MB2 'Heel of bread' dragged from the pack into the empty chest lies in it (0 -> 0)
  FAIL: MB5 the wheel brings the land nearer (362 m -> 299 m wide)
  FAIL: MB7 farewell by clicks ends the talk
  FAIL: MB12 a drag turns the camera (35.0 -> 35.0)
  FAIL: MB12 a click leaves the photo mode (no button says so)
```
