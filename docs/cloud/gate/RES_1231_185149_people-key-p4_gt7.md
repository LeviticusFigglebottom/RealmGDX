# RES 1231_185149_people-key-p4_gt7
- **FINAL**, GT7, 2026-12-31 19:24 UTC. claude/prod-people-p4 cfab5336f. **Taken by GT7, 18:54 UTC: test_talk_scenes, test_talk_face_hamlet, test_talk_face_valley, test_talk_named.** What is not named here is not mine.
- Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME per run, up to 3 jobs beside; extensions built from the branch's own sources.
- **2 green, 3 red.** SCRIPT ERROR lines: 1. Orphan or leak lines: 2 suites.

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
