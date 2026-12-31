# RES 1231_212823_quests-z_gt7 (FINAL)
- **FINAL**, GT7, 2026-12-31 21:45 UTC. claude/prod-quests-p4 27736274b. **Taken by GT7, 21:32 UTC: test_first_evening_hall, test_evening_by_mouse.** What is not named here is not mine.
- Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME per run, up to 3 jobs beside; extensions built from the branch's own sources.
- **1 green, 1 red.** SCRIPT ERROR lines: 0. Orphan or leak lines: 0 suites.

## Red
- `test_evening_by_mouse` rc 1, 147 s, 0 SCRIPT ERROR, peak 4726 MB, 1 beside at start
    - FAIL STOP the driver waits for: the arrival's card to close -- ["", "", "", (3.55, 3.259167, 7.87), "flagon"]

## Green
| suite | commit | verdict | s | peak GB | orphan or leak lines |
|---|---|---|---|---|---|
| test_first_evening_hall | 27736274b | pass | 283 | 5.3 | 0 |
