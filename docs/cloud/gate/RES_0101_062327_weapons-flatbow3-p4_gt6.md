# Result 0101_062327_weapons-flatbow3-p4_gt6 (FINAL, complete, by GT6)
- branch: claude/prod-weapons-flatbow3 @ 4147df39; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **4 pass, 0 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 1

taken by GT6: suites test_board_air, test_gear_on_back, test_arms_worn, test_ride_pose, test_cloak_under_board, test_at_ease, test_list_guard, 06:23 UTC. **What is not named here is free.**

**test_cloak_under_board and test_list_guard are not on 4147df39**, so nobody can run them there.

The rest is not begun here: superseded by 0101_062358_weapons-flatbow4-p4, which GT7 has whole.

test_board_air and test_gear_on_back are green on 4147df39. (test_board_air measures a shield over a bow against the same shield alone; the air under the shield alone, 25 and 28 cm at the foot, is no row of it.)

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_board_air [--fixed-fps 60] | 4147df39 | pass | 68 | 3.6 | 0 |
| test_gear_on_back [--fixed-fps 60] | 4147df39 | pass | 52 | 3.6 | 0 |
| test_arms_worn [--fixed-fps 60] | 4147df39 | pass | 38 | 3.7 | 0 |
| test_ride_pose | 4147df39 | pass | 42 | 3.6 | 0 |

