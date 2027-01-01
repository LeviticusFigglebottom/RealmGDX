# RES 1231_190725_people-scenes2-p4_gt7 (FINAL)
- **FINAL**, GT7, 2027-01-01 10:49 UTC. claude/prod-people-p4 86cf38b46. **Taken by GT7, 19:24 UTC: test_talk_scenes.** What is not named here is not mine.
- Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME per run, up to 3 jobs beside; extensions built from the branch's own sources.
- **2 green, 2 red.** SCRIPT ERROR lines: 0. Orphan or leak lines: 1 suites.

**Why the click on Leave still finds nothing (TS6, TS9): the test's page is 2 by 2, and `root.size` cannot change that.** A headless root window has size (0, 0) whatever is written to `root.size`; its visible area is 1600 by 900 all the same, from the project's stretch base. When the valley starts, `valley_hud.gd:202` turns `content_scale_mode` off because the window has no size, and the area falls to 2 by 2.
Mend for the test, before the click: `root.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS`, then a few frames. A copy with that runs here as "mended copy, content scaling on at the click". The rows "probe" set `root.size` and prove only that it does nothing.

`test_talk_named:mended copy` (v.ai_director.residents for v.world.residents in line 206) is green: TN1 to TN7.

## Red
- `test_talk_scenes` rc 1, 123 s, 0 SCRIPT ERROR, peak 6158 MB, 1 beside at start
    - [FAIL] TS6 :: a click on Leave leaves -- nothing of LeaveButton, mouse mode 0, at (1217.5, 702.5) in (2.0, 2.0)
    - [FAIL] TS9 :: the mouse leaves; after the end: her usual menu, the bed in it -- [false, "nothing of LeaveButton, mouse mode 0, at (1293.5, 656.5) in (2.0, 2.0)", ["errand:ask", "topic:rumours", "topic:people", "topic:self", "topic:smalltalk", "topic:ruler", "topic:prices", "flagon:room", "attitude:charm", "attitude:bribe", "attitude:threaten", "stories:ask", "farewell"]]
    - TALK SCENES: FAIL (30 checks, 2 failed)
- `test_talk_scenes:probe, the size set again at the click` rc 1, 120 s, 0 SCRIPT ERROR, peak 5914 MB, 1 beside at start
    - [FAIL] TS6 :: a click on Leave leaves -- nothing of LeaveButton, mouse mode 0, at (1217.5, 702.5) in (2.0, 2.0)
    - [FAIL] TS9 :: the mouse leaves; after the end: her usual menu, the bed in it -- [false, "nothing of LeaveButton, mouse mode 0, at (1293.5, 656.5) in (2.0, 2.0)", ["errand:ask", "topic:rumours", "topic:people", "topic:self", "topic:smalltalk", "topic:ruler", "topic:prices", "flagon:room", "attitude:charm", "attitude:bribe", "attitude:threaten", "stories:ask", "farewell"]]
    - TALK SCENES: FAIL (30 checks, 2 failed)

## Green
| suite | commit | verdict | s | peak GB | orphan or leak lines |
|---|---|---|---|---|---|
| test_talk_named -- mended copy | 86cf38b46 | pass | 334 | 5.6 | yes |
| test_talk_scenes -- mended copy, content scaling on at the click | 86cf38b46 | pass | 181 | 6.1 | 0 |
