# RES 0101_035957_interface-purse2-p4_gt7 (FINAL)
- **FINAL**, GT7, 2027-01-01 04:17 UTC. claude/prod-interface-pointer-words c383764ad. **Taken by GT7, 04:00 UTC: test_task_card_live, test_mouse_business, test_every_script_loads.** What is not named here is not mine.
- Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME per run, up to 3 jobs beside; extensions built from the branch's own sources.
- **2 green, 1 red.** SCRIPT ERROR lines: 0. Orphan or leak lines: 0 suites.

## Red
- `test_mouse_business` rc 1, 119 s, 0 SCRIPT ERROR, peak 4948 MB, 1 beside at start
    - FAIL: MB5 the wheel brings the land nearer (390 m -> 322 m wide)

## Green
| suite | commit | verdict | s | peak GB | orphan or leak lines |
|---|---|---|---|---|---|
| test_task_card_live | c383764ad | pass | 107 | 4.7 | 0 |
| test_every_script_loads | c383764ad | pass | 100 | 3.5 | 0 |
