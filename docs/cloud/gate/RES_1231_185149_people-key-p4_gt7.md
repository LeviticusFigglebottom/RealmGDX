# RES 1231_185149_people-key-p4_gt7 (FINAL)
- **FINAL**, GT7, 2027-01-01 08:46 UTC. claude/prod-people-p4 cfab5336f. **Taken by GT7, 18:54 UTC: test_talk_scenes, test_talk_face_hamlet, test_talk_face_valley, test_talk_named.** What is not named here is not mine.
- Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME per run, up to 3 jobs beside; extensions built from the branch's own sources.
- **2 green, 3 red.** SCRIPT ERROR lines: 1. Orphan or leak lines: 2 suites.

**test_talk_named stops at its line 206 with a SCRIPT ERROR: the test's fault, not the game's.** `v.world.residents`: ValleyWorld has no `residents`. TN6 and TN7 pass before it; TN1 to TN5 never ran. The line is the same on 86cf38b46 and 2acc5f7ce. Mend: `v.ai_director.residents` (as test_pleas_left:37). A copy with that one word and a window of 1280x720 runs here on 86cf38b46, its rows in 1231_190725_people-scenes2-p4_gt7 as "test_talk_named:mended copy".
It then stood silent until I ended it (the coroutine was dead), so rc 124 or 143 is no verdict of time.

**test_talk_scenes TS6 and TS9 (a click on Leave):** the headless window is 2 by 2 pixels. The lane has found this itself (86cf38b46); that commit runs here as 1231_190725. My own probe set the size in `_run` and the window was 2 by 2 all the same.

## Red
- `test_talk_scenes` rc 1, 133 s, 0 SCRIPT ERROR, peak 6129 MB, 0 beside at start
    - [FAIL] TS6 :: a click on Leave leaves -- nothing of LeaveButton, mouse mode 0, at (1217.5, 702.5) in (2.0, 2.0)
    - [FAIL] TS9 :: the mouse leaves; after the end: her usual menu, the bed in it -- [false, "nothing of LeaveButton, mouse mode 0, at (1293.5, 656.5) in (2.0, 2.0)", ["errand:ask", "topic:rumours", "topic:people", "topic:self", "topic:smalltalk", "topic:ruler", "topic:prices", "flagon:room", "attitude:charm", "attitude:bribe", "attitude:threaten", "stories:ask", "farewell"]]
    - TALK SCENES: FAIL (30 checks, 2 failed)
- `test_talk_scenes:probe, root.size 1600x900` rc 1, 114 s, 0 SCRIPT ERROR, peak 5972 MB, 1 beside at start
    - [FAIL] TS6 :: a click on Leave leaves -- nothing of LeaveButton, mouse mode 0, at (1217.5, 702.5) in (2.0, 2.0)
    - [FAIL] TS9 :: the mouse leaves; after the end: her usual menu, the bed in it -- [false, "nothing of LeaveButton, mouse mode 0, at (1293.5, 656.5) in (2.0, 2.0)", ["errand:ask", "topic:rumours", "topic:people", "topic:self", "topic:smalltalk", "topic:ruler", "topic:prices", "flagon:room", "attitude:charm", "attitude:bribe", "attitude:threaten", "stories:ask", "farewell"]]
    - TALK SCENES: FAIL (30 checks, 2 failed)
- `test_talk_named` rc -15, 1347 s, 1 SCRIPT ERROR, peak 5538 MB, 1 beside at start
    - SCRIPT ERROR: Invalid access to property or key 'residents' on a base object of type 'Node3D (ValleyWorld)'.

## Green
| suite | commit | verdict | s | peak GB | orphan or leak lines |
|---|---|---|---|---|---|
| test_talk_face_hamlet | cfab5336f | pass | 141 | 4.6 | yes |
| test_talk_face_valley | cfab5336f | pass | 88 | 4.5 | yes |
