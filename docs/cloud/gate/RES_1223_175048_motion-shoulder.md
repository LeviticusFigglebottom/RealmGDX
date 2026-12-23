# Result 1223_175048_motion-shoulder (final, 18:12 UTC, by GT3)
- branch: claude/prod-motion-shoulder @ c804cc800; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

15 pass, 1 not; SCRIPT ERROR lines 0; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_arm_clear | PASS | 21 | 0.3 | 3 |
| test_arms_worn | PASS | 5 | 0.2 | 3 |
| test_at_ease | **red** | 267 | 2.0 | 3 |
| test_bow_draw_pose | PASS | 3 | 0.3 | 3 |
| test_every_script_loads | PASS | 149 | 2.1 | 3 |
| test_figures | PASS | 5 | 0.2 | 3 |
| test_hand_grip | PASS | 27 | 0.3 | 3 |
| test_relaxed_no_cost | PASS | 11 | 0.3 | 3 |
| test_ride_pose | PASS | 9 | 0.3 | 3 |
| test_rig | PASS | 132 | 0.3 | 3 |
| test_saddle_fight | PASS | 45 | 0.3 | 3 |
| test_shoulder_attach | PASS | 10 | 0.2 | 3 |
| test_skirts | PASS | 79 | 0.3 | 3 |
| test_viewmodel_coverage | PASS | 13 | 0.3 | 3 |
| test_weapon_fit | PASS | 28 | 0.3 | 3 |
| test_windup_pose_face | PASS | 21 | 0.3 | 3 |

test_at_ease:
```
  [FAIL] small, bastard_longsword : run, he draws: the left hand does not jump -- 22.4 cm in a tick (tick 27, reach 0.47)
  [FAIL] small, crossbow : stand, he draws: the right hand does not jump -- 14.9 cm in a tick (tick 3, reach 0.07)
  [FAIL] tall, bastard_longsword : run, he draws: the left hand does not jump -- 15.5 cm in a tick (tick 27, reach 0.47)
  [FAIL] plate, bastard_longsword : run, he draws: the left hand does not jump -- 15.5 cm in a tick (tick 27, reach 0.47)
```
