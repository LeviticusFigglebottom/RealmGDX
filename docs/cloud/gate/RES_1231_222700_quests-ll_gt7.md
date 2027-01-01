# RES 1231_222700_quests-ll_gt7 (FINAL)
- **FINAL**, GT7, 2027-01-01 10:49 UTC. claude/prod-quests-pointer-trial1-p4 b05e8f0a7. **Taken by GT7, 22:30 UTC: test_evening_by_mouse, test_first_evening_hall, test_every_script_loads.** What is not named here is not mine.
- Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME per run, up to 3 jobs beside; extensions built from the branch's own sources.
- **2 green, 2 red.** SCRIPT ERROR lines: 3. Orphan or leak lines: 0 suites.

**test_every_script_loads: one file of 3899 does not load, tests/ui/test_card_to_read.gd.** It calls `Mouse.click(sv, button, false)` with three arguments; `click` in tests/ui/mouse_reach_audit.gd takes two, on the pointer branch's own commit 01b697954 as well, so it is not the join's fault.
**test_evening_by_mouse gets past the arrival's card by itself now** (01b697954 mends the lost first click in the game) and stops at `flagon:room_take`: the twelfth row lies at y 992 on a page 900 high, and the test does not scroll. A copy that scrolls the row into sight first runs here as "scrolls to the row first" and shows the rest of the evening.

**22:47 UTC: with the row scrolled into sight the whole first evening goes through by the pointer alone, 16 of 16** (every page: the arrival's card, Marta's talk, the journal's card, the bar's wait card, the key, goodbye). Mend for the driver, in `_click`: climb to the ScrollContainer above the button, `ensure_control_visible(b)`, four frames, then click.

## Red
- `test_evening_by_mouse` rc 1, 235 s, 0 SCRIPT ERROR, peak 5217 MB, 1 beside at start
    - FAIL MOUSE the pointer is free and on Choice11 -- ["nothing", 0, (901.0, 992.0)]
    - FAIL STOP the driver waits for: the row flagon:room_take -- ["", "dialogue,talk", "", (-20.32199, 3.071993, -22.34405), "aldric"]
- `test_every_script_loads` rc 1, 102 s, 3 SCRIPT ERROR, peak 3387 MB, 1 beside at start
    - SCRIPT ERROR: Parse Error: Too many arguments for "click()" call. Expected at most 2 but received 3.
    - SCRIPT ERROR: Parse Error: Too many arguments for "click()" call. Expected at most 2 but received 3.
    - SCRIPT ERROR: Parse Error: Too many arguments for "click()" call. Expected at most 2 but received 3.
    - FAIL ES0 3899 scripts load  [res://tests/ui/test_card_to_read.gd]

## Green
| suite | commit | verdict | s | peak GB | orphan or leak lines |
|---|---|---|---|---|---|
| test_first_evening_hall | b05e8f0a7 | pass | 296 | 5.3 | 0 |
| test_evening_by_mouse -- mended copy, scrolls to the row first | b05e8f0a7 | pass | 298 | 5.5 | 0 |
