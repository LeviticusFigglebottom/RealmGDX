# RES 1231_212823_quests-z_gt7 (FINAL)
- **FINAL**, GT7, 2027-01-01 08:58 UTC. claude/prod-quests-p4 27736274b. **Taken by GT7, 21:32 UTC: test_first_evening_hall, test_evening_by_mouse.** What is not named here is not mine.
- Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME per run, up to 3 jobs beside; extensions built from the branch's own sources.
- **1 green, 5 red.** SCRIPT ERROR lines: 2. Orphan or leak lines: 0 suites.

**test_evening_by_mouse: the cause of the stop at the arrival's card, seen in a probe that prints what the button gets.** The pointer is on the button, the press arrives (button_down), and before the release the button is freed: button_up comes, `pressed` never does. Why:
1. `InputDeviceMode.set_mode` raises `revision` at the first real event of a session, although the device was "keys" before it too (no pad connected, `mode()` said "keys" already).
2. `RoadChoicePanel._process` sees another `KeyCap.glyph_stamp()` and builds all its buttons anew, in the middle of the click.

**In the game** an earlier key or click, or a mouse movement of 6 px in one event, has mostly used up that first change. But whoever plays with a pad and takes the mouse loses his first click on this card if the pointer lay there already; read in the code, not played. Two small cures, either is enough: `set_mode` raises `revision` only if `mode(slot)` really changes; the card does not rebuild while one of its buttons is held.
**In the test:** a movement with `relative` of 6 px or more before the click. The copy "the mouse moves before it clicks" confirms the cause: the card then builds its buttons anew at the movement, and the button the test had fetched before is gone (SCRIPT ERROR, previously freed). So the test has to move first and fetch the button after; a copy that does so is "moved first and then fetched the button".
The window of 2 by 2 was not the cause here: this test turns the scaling on for its click by itself. The rows "content scaling kept on" and "probe" are my own copies, not verdicts.

**22:23 UTC, the last copy (moves first, then fetches the button) gets past the arrival's card: 10 rows green with the pointer alone** (EH1 to EH4: the hall, Marta's scene, save and load, dice, songs). It stops at the next thing: the row `flagon:room_take` ("Choice11", the twelfth on Marta's page) lies at y 992 on a page 900 high, so the click falls below the screen. A hand would turn the wheel first; the driver has to scroll the row into sight (`ensure_control_visible`) before it clicks. Whether twelve rows and a scroll are right for the one thing he came for, the bed, is for QUESTS and PEOPLE.

## Red
- `test_evening_by_mouse` rc 1, 147 s, 0 SCRIPT ERROR, peak 4726 MB, 1 beside at start
    - FAIL STOP the driver waits for: the arrival's card to close -- ["", "", "", (3.55, 3.259167, 7.87), "flagon"]
- `test_evening_by_mouse:mended copy, content scaling kept on` rc 1, 143 s, 0 SCRIPT ERROR, peak 4828 MB, 1 beside at start
    - FAIL STOP the driver waits for: the arrival's card to close -- ["", "", "", (3.55, 3.259167, 7.87), "flagon"]
- `test_evening_by_mouse:probe, what the button gets` rc 1, 167 s, 1 SCRIPT ERROR, peak 4864 MB, 1 beside at start
    - SCRIPT ERROR: Invalid type in function '_say' in base 'SceneTree (zz_evening_by_mouse.gd)'. The Object-derived class of argument 2 (previously freed) is not a subclass of the expected argument class.
    - FAIL STOP the driver waits for: the arrival's card to close -- ["", "", "", (3.55, 3.259167, 7.87), "flagon"]
- `test_evening_by_mouse:mended copy, the mouse moves before it clicks` rc 1, 147 s, 1 SCRIPT ERROR, peak 4838 MB, 2 beside at start
    - SCRIPT ERROR: Invalid access to property or key 'name' on a base object of type 'previously freed'.
    - FAIL STOP the driver waits for: the arrival's card to close -- ["", "", "", (3.55, 3.259167, 7.87), "flagon"]
- `test_evening_by_mouse:mended copy, moved first and then fetched the button` rc 1, 233 s, 0 SCRIPT ERROR, peak 5174 MB, 1 beside at start
    - FAIL MOUSE the pointer is free and on Choice11 -- ["nothing", 0, (901.0, 992.0)]
    - FAIL STOP the driver waits for: the row flagon:room_take -- ["", "dialogue,talk", "", (-20.32199, 3.070882, -22.29702), "aldric"]

## Green
| suite | commit | verdict | s | peak GB | orphan or leak lines |
|---|---|---|---|---|---|
| test_first_evening_hall | 27736274b | pass | 283 | 5.3 | 0 |
