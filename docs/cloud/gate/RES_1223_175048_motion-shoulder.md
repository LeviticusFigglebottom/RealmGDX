# Result 1223_175048_motion-shoulder (final, 18:19 UTC, by GT3)
- branch: claude/prod-motion-shoulder @ c804cc800; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**c804cc80: 15 of 16 suites are green; test_at_ease is red in four rows of the new drawing test (1216 of 1220; HAND_TICK allows 14 cm):**

```
small, bastard_longsword : run, he draws: the left hand does not jump -- 22.4 cm in a tick (tick 27, reach 0.47)
tall,  bastard_longsword : run, he draws: the left hand does not jump -- 15.5 cm in a tick (tick 27, reach 0.47)
plate, bastard_longsword : run, he draws: the left hand does not jump -- 15.5 cm in a tick (tick 27, reach 0.47)
small, crossbow          : stand, he draws: the right hand does not jump -- 14.9 cm in a tick (tick 3, reach 0.07)
```

- The long sword is red only **running**; it is the same tick 27 (reach 0.47) for all, and robe is just under there (13.1 cm). It is the left hand, so it looks like the off hand coming to the haft while the arm swings with the run.
- The crossbow is at the limit for everyone: 14.9 small, 12.8 tall and plate, 11.9 robe, at tick 3.
- The rows step the figure by 1/60 s themselves, so load has no part in them. A second run gives the same four rows. The next commit f68ea6ab (1223_181729) is about the long sword; plant=3 runs there.
- The trace of tick 27, two of the men: left hand (0.050, 0.010, 0.173) -> (0.009, 0.195, 0.292) and (0.074, 0.005, 0.123) -> (0.013, 0.123, 0.203), seen from the trunk, ready_w 1.00, full 0.76.

15 pass, 2 not; SCRIPT ERROR lines 0; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_arm_clear | PASS | 21 | 0.3 | 3 |
| test_arms_worn | PASS | 5 | 0.2 | 3 |
| test_at_ease | **red** | 267 | 2.0 | 3 |
| test_at_ease.run2 | **red** | 252 | 2.0 | 3 |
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

test_at_ease.run2:
```
  [FAIL] small, bastard_longsword : run, he draws: the left hand does not jump -- 22.4 cm in a tick (tick 27, reach 0.47)
  [FAIL] small, crossbow : stand, he draws: the right hand does not jump -- 14.9 cm in a tick (tick 3, reach 0.07)
  [FAIL] tall, bastard_longsword : run, he draws: the left hand does not jump -- 15.5 cm in a tick (tick 27, reach 0.47)
  [FAIL] plate, bastard_longsword : run, he draws: the left hand does not jump -- 15.5 cm in a tick (tick 27, reach 0.47)
```
