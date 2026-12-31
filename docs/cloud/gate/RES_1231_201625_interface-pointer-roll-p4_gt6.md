# Result 1231_201625_interface-pointer-roll-p4_gt6 (FINAL, complete, by GT6)
- branch: claude/prod-pointer @ 7e57acbe; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **2 pass, 1 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

taken by GT6: suites test_roll_key, test_pointer_rule, test_mouse_business, test_camera_lock_mouse, 20:23 UTC. **What is not named here is free.**

test_roll_key had not begun and runs on fd14ed76 instead, which holds this commit (1231_202827_interface-trade-p4).

**test_mouse_business: 4 red, nothing new.** They are among the five of 76ae232f (RES_1231_190343_interface-trade_gt6); T's branch fc313bc5, which is not in this commit, has the farewell and the photo mode cured. The wheel, red on 76ae232f, is green here. The failing lines stand below.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_pointer_rule | 7e57acbe | pass | 179 | 4.7 | 0 |
| test_mouse_business | 7e57acbe | **FAIL** rc=4 | 179 | 4.7 | 0 |
| test_camera_lock_mouse | 7e57acbe | pass | 64 | 3.3 | 0 |

**test_mouse_business** @ 7e57acbe (rc=4, 179 s)
```
  FAIL: MB2 'Heel of bread' dragged from the pack into the empty chest lies in it (0 -> 0)
  FAIL: MB7 farewell by clicks ends the talk
  FAIL: MB12 a drag turns the camera (35.0 -> 35.0)
  FAIL: MB12 a click leaves the photo mode (no button says so)
```
