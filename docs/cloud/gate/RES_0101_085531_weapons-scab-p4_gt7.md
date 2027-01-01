# RES 0101_085531_weapons-scab-p4_gt7
- **in work, 4 to go**, GT7, 2027-01-01 09:02 UTC. claude/prod-weapons-scabbard feaf9bd9a. **Taken by GT7, 08:56 UTC: test_board_air, test_gear_on_back, test_arms_worn, test_gear_through_play, test_cloak_under_board, test_every_script_loads.** What is not named here is not mine.
- Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME per run, up to 3 jobs beside; extensions built from the branch's own sources.
- **1 green, 1 red.** SCRIPT ERROR lines: 0. Orphan or leak lines: 0 suites.

## Red
- `test_board_air` rc 3, 62 s, 0 SCRIPT ERROR, peak 3645 MB, 1 beside at start
    - [FAIL] BA1 :: kite_shield +bow +cloak, stand: air under it 11.7 cm at the top, 5.5 in the middle, 18.5 at the foot; with no bow 5.0, 5.5, 15.0
    - [FAIL] BA1 :: heater_shield +bow +cloak, stand: air under it 2.1 cm at the top, 8.7 in the middle, 18.7 at the foot; with no bow 1.2, 3.4, 18.4
    - [FAIL] BA1 :: heater_shield +bow +cloak, stand: air under it 2.1 cm at the top, 8.7 in the middle, 18.7 at the foot; with no bow 1.2, 3.5, 18.5

## Green
| suite | commit | verdict | s | peak GB | orphan or leak lines |
|---|---|---|---|---|---|
| test_arms_worn | feaf9bd9a | pass | 40 | 3.6 | 0 |
