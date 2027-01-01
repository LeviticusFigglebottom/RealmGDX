# RES 0101_112853_interface-pi1-p4_gt7 (FINAL)
- **FINAL**, GT7, 2027-01-01 11:46 UTC. claude/prod-interface-p4 6c440cba1. **Taken by GT7, 11:34 UTC: test_awareness_eye, test_every_script_loads.** What is not named here is not mine.
- Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME per run, up to 3 jobs beside; extensions built from the branch's own sources.
- **1 green, 2 red.** SCRIPT ERROR lines: 0. Orphan or leak lines: 1 suites.

**[ERR] in test_awareness_eye is my box's fault, not yours:** my tree had import notes of three sounds of another branch (pe_door_scratch) lying in it. Taken out, and the suite runs again here.
**AE8 is red all the same:** at text size 1.75 the eye's top is at 656.0, its place begins at 658.0: 2 px above it. Across it lies inside.

## Red
- `test_awareness_eye` rc 2, 147 s, 0 SCRIPT ERROR, peak 4798 MB, 1 beside at start
    - [FAIL] [AE8] in its own place at the smallest and largest text  [["1.75: [P: (560.5, 656.0), S: (479.0, 34.0)] in [P: (504.0, 658.0), S: (592.0, 36.0)], a notice stands: false \'The eye shows whether you are seen. Shut: by nobody.\'"]]
    - [FAIL] [ERR] no script error  [["resource_format_binary.cpp:1142 load Condition \"err != OK\" is true. Returning: Ref<Resource>() Cannot open file \'res://.godot/imported/pe_door_scratch_1.ogg-37e138e1cc0257b932fcc4db9ec4d7c0.oggvorbisstr\'.", "resource_loader.cpp:317 _load Condition \"found\" is true. Returning: Ref<Resource>() Failed loading resource: res://.godot/imported/pe_door_scratch_1.ogg-37e138e1cc0257b932fc
- `test_awareness_eye: again on a clean import` rc 1, 145 s, 0 SCRIPT ERROR, peak 4775 MB, 0 beside at start
    - [FAIL] [AE8] in its own place at the smallest and largest text  [["1.75: [P: (560.5, 656.0), S: (479.0, 34.0)] in [P: (504.0, 658.0), S: (592.0, 36.0)], a notice stands: false \'The eye shows whether you are seen. Shut: by nobody.\'"]]

## Green
| suite | commit | verdict | s | peak GB | orphan or leak lines |
|---|---|---|---|---|---|
| test_every_script_loads | 6c440cba1 | pass | 147 | 3.6 | 0 |
