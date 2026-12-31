# RES 1231_222700_quests-ll_gt7
- **in work, 2 to go**, GT7, 2026-12-31 22:37 UTC. claude/prod-quests-pointer-trial1-p4 b05e8f0a7. **Taken by GT7, 22:30 UTC: test_evening_by_mouse, test_first_evening_hall, test_every_script_loads.** What is not named here is not mine.
- Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME per run, up to 3 jobs beside; extensions built from the branch's own sources.
- **0 green, 1 red.** SCRIPT ERROR lines: 0. Orphan or leak lines: 0 suites.

## Red
- `test_evening_by_mouse` rc 1, 235 s, 0 SCRIPT ERROR, peak 5217 MB, 1 beside at start
    - FAIL MOUSE the pointer is free and on Choice11 -- ["nothing", 0, (901.0, 992.0)]
    - FAIL STOP the driver waits for: the row flagon:room_take -- ["", "dialogue,talk", "", (-20.32199, 3.071993, -22.34405), "aldric"]

## Green
| suite | commit | verdict | s | peak GB | orphan or leak lines |
|---|---|---|---|---|---|
none yet
