# RES 1231_212823_quests-z_gt7 (FINAL)
- **FINAL**, GT7, 2026-12-31 22:07 UTC. claude/prod-quests-p4 27736274b. **Taken by GT7, 21:32 UTC: test_first_evening_hall, test_evening_by_mouse.** What is not named here is not mine.
- Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME per run, up to 3 jobs beside; extensions built from the branch's own sources.
- **1 green, 3 red.** SCRIPT ERROR lines: 1. Orphan or leak lines: 0 suites.

**test_evening_by_mouse stops at the first click because the headless page is 2 by 2** (det == 0, twice): `valley_hud.gd:202` turns `content_scale_mode` off when the window has no size, and headless it never has one; `root.size` stays (0, 0) whatever is written to it, so setting it cannot help (GT9 and I both tried). What works: `root.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS` before the click; test_talk_scenes TS6 and TS9 turned green by it (1231_190725_people-scenes2-p4_gt7). **But not here (22:00 UTC, I claimed too much before): this test already turns the scaling on for its click, the pointer does find the button (no MOUSE row is red), and the card stays all the same.** The red row "content scaling kept on" says the same. A probe that prints what the button gets runs next.

## Red
- `test_evening_by_mouse` rc 1, 147 s, 0 SCRIPT ERROR, peak 4726 MB, 1 beside at start
    - FAIL STOP the driver waits for: the arrival's card to close -- ["", "", "", (3.55, 3.259167, 7.87), "flagon"]
- `test_evening_by_mouse:mended copy, content scaling kept on` rc 1, 143 s, 0 SCRIPT ERROR, peak 4828 MB, 1 beside at start
    - FAIL STOP the driver waits for: the arrival's card to close -- ["", "", "", (3.55, 3.259167, 7.87), "flagon"]
- `test_evening_by_mouse:probe, what the button gets` rc 1, 167 s, 1 SCRIPT ERROR, peak 4864 MB, 1 beside at start
    - SCRIPT ERROR: Invalid type in function '_say' in base 'SceneTree (zz_evening_by_mouse.gd)'. The Object-derived class of argument 2 (previously freed) is not a subclass of the expected argument class.
    - FAIL STOP the driver waits for: the arrival's card to close -- ["", "", "", (3.55, 3.259167, 7.87), "flagon"]

## Green
| suite | commit | verdict | s | peak GB | orphan or leak lines |
|---|---|---|---|---|---|
| test_first_evening_hall | 27736274b | pass | 283 | 5.3 | 0 |
