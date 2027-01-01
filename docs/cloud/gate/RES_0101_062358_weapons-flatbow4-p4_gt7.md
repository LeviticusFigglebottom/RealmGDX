# RES 0101_062358_weapons-flatbow4-p4_gt7 (FINAL)
- **FINAL**, GT7, 2027-01-01 08:30 UTC. claude/prod-weapons-flatbow4 10182a888. **Taken by GT7, 06:24 UTC: test_board_air, test_gear_on_back, test_arms_worn, test_ride_pose, test_cloak_under_board, test_at_ease, test_list_guard, test_every_script_loads.** What is not named here is not mine.
- Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME per run, up to 3 jobs beside; extensions built from the branch's own sources.
- **7 green, 0 red.** SCRIPT ERROR lines: 0. Orphan or leak lines: 1 suites.

test_cloak_under_board does not exist on 10182a888 (no file of that name); it lives on claude/prod-motion-board-p4. test_list_guard is the tool tools/ci/test_list_guard.
**All seven that exist are green, test_board_air and test_gear_on_back with them:** the owner's shield that stood off his back. test_gear_on_back had 124 failing checks on 2cbd6b0c4 and 110 on 6333e78fd (31 December).

## Red
none

## Green
| suite | commit | verdict | s | peak GB | orphan or leak lines |
|---|---|---|---|---|---|
| test_list_guard | 10182a888 | pass | 2 | 0.0 | 0 |
| test_board_air | 10182a888 | pass | 62 | 3.5 | 0 |
| test_gear_on_back | 10182a888 | pass | 46 | 3.5 | 0 |
| test_arms_worn | 10182a888 | pass | 34 | 3.6 | 0 |
| test_ride_pose | 10182a888 | pass | 38 | 3.5 | yes |
| test_at_ease | 10182a888 | pass | 165 | 3.7 | 0 |
| test_every_script_loads | 10182a888 | pass | 104 | 3.5 | 0 |
