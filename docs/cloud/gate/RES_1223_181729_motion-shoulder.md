# Result 1223_181729_motion-shoulder (final, 18:58 UTC, by GT3)
- branch: claude/prod-motion-shoulder @ f68ea6ab6; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**f68ea6ab: the long sword is mended; one row of test_at_ease is left (1219 of 1220):**

```
small, crossbow : stand, he draws: the right hand does not jump -- 14.9 cm in a tick (tick 3, reach 0.07)
```

- Long sword, running, left hand: 5.9 cm small, 6.6 tall and plate, 7.3 robe (22.4, 15.5, 15.5 and 13.1 on c804cc80).
- The crossbow is as it was on c804cc80, to the millimetre, for all four: 14.9 small, 12.8 tall and plate, 11.9 robe, at tick 3 (reach 0.07), right hand, standing; 14 allowed. The rows step by 1/60 s themselves, so it is not load, and I do not repeat it.
- The other fifteen suites are green. **plant=3 fails as it must**, in 174 rows, all of drawing or putting away.
- The next commit 6ad0a66d (1223_185257) is about the crossbow.

15 pass, 2 not; SCRIPT ERROR lines 0; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_arm_clear | PASS | 25 | 0.3 | 3 |
| test_arms_worn | PASS | 4 | 0.2 | 3 |
| test_at_ease | **red** | 255 | 2.0 | 3 |
| test_at_ease_plant_3.MUST_FAIL | **red** | 259 | 2.0 | 3 |
| test_bow_draw_pose | PASS | 5 | 0.3 | 3 |
| test_every_script_loads | PASS | 139 | 2.1 | 3 |
| test_figures | PASS | 5 | 0.2 | 3 |
| test_hand_grip | PASS | 32 | 0.3 | 3 |
| test_relaxed_no_cost | PASS | 11 | 0.3 | 3 |
| test_ride_pose | PASS | 7 | 0.3 | 3 |
| test_rig | PASS | 130 | 0.3 | 3 |
| test_saddle_fight | PASS | 41 | 0.3 | 3 |
| test_shoulder_attach | PASS | 15 | 0.3 | 3 |
| test_skirts | PASS | 72 | 0.3 | 3 |
| test_viewmodel_coverage | PASS | 14 | 0.3 | 3 |
| test_weapon_fit | PASS | 36 | 0.3 | 3 |
| test_windup_pose_face | PASS | 20 | 0.3 | 3 |

test_at_ease:
```
  [FAIL] small, crossbow : stand, he draws: the right hand does not jump -- 14.9 cm in a tick (tick 3, reach 0.07)
```

test_at_ease_plant_3.MUST_FAIL:
```
  [FAIL] small, arming_sword heater_shield: run, he draws: the arm by the hilt goes no faster than an arm does -- 0.27 rad in a tick
  [FAIL] small, falchion buckler: run, he draws: the arm by the hilt goes no faster than an arm does -- 0.27 rad in a tick
  [FAIL] small, battle_axe kite_shield: stand, he draws: the arm by the hilt goes no faster than an arm does -- 0.21 rad in a tick
  [FAIL] small, battle_axe kite_shield: run, he draws: the arm by the hilt goes no faster than an arm does -- 0.17 rad in a tick
  [FAIL] small, flanged_mace round_shield: stand, he draws: the arm by the hilt goes no faster than an arm does -- 0.60 rad in a tick
  [FAIL] small, flanged_mace round_shield: stand, he draws: the left hand does not jump -- 27.7 cm in a tick (tick 13, reach 0.23)
  [FAIL] small, flanged_mace round_shield: stand, he puts away: the arm by the hilt goes no faster than an arm does -- 0.60 rad in a tick
  [FAIL] small, flanged_mace round_shield: stand, he puts away: the left hand does not jump -- 25.8 cm in a tick (tick 133, reach 0.23)
  [FAIL] small, flanged_mace round_shield: run, he draws: the arm by the hilt goes no faster than an arm does -- 0.60 rad in a tick
  [FAIL] small, flanged_mace round_shield: run, he draws: the left hand does not jump -- 19.0 cm in a tick (tick 13, reach 0.23)
  [FAIL] small, flanged_mace round_shield: run, he puts away: the arm by the hilt goes no faster than an arm does -- 0.60 rad in a tick
  [FAIL] small, flanged_mace round_shield: run, he puts away: the left hand does not jump -- 26.3 cm in a tick (tick 133, reach 0.23)
  [FAIL] small, rondel_dagger tower_shield: stand, he draws: the arm by the hilt goes no faster than an arm does -- 0.36 rad in a tick
  [FAIL] small, rondel_dagger tower_shield: stand, he draws: the left hand does not jump -- 17.0 cm in a tick (tick 13, reach 0.23)
  [FAIL] small, rondel_dagger tower_shield: stand, he puts away: the arm by the hilt goes no faster than an arm does -- 0.33 rad in a tick
  [FAIL] small, rondel_dagger tower_shield: run, he draws: the arm by the hilt goes no faster than an arm does -- 0.30 rad in a tick
  [FAIL] small, rondel_dagger tower_shield: run, he puts away: the arm by the hilt goes no faster than an arm does -- 0.44 rad in a tick
  [FAIL] small, rondel_dagger tower_shield: run, he puts away: the left hand does not jump -- 18.3 cm in a tick (tick 139, reach 0.33)
  [FAIL] small, bastard_longsword : stand, he draws: the left hand does not jump -- 70.2 cm in a tick (tick 19, reach 0.33)
  [FAIL] small, bastard_longsword : run, he draws: the left hand does not jump -- 67.5 cm in a tick (tick 19, reach 0.33)
  [FAIL] small, bastard_longsword : run, he draws: the right hand does not jump -- 20.5 cm in a tick (tick 8, reach 0.15)
  [FAIL] small, bastard_longsword : run, he puts away: the right hand does not jump -- 15.0 cm in a tick (tick 149, reach 0.50)
  [FAIL] small, war_hammer : run, he draws: the arm by the hilt goes no faster than an arm does -- 0.27 rad in a tick
  [FAIL] small, recurve_bow : stand, he draws: the left hand does not jump -- 37.7 cm in a tick (tick 9, reach 0.17)
  [FAIL] small, recurve_bow : stand, he puts away: the left hand does not jump -- 37.6 cm in a tick (tick 146, reach 0.45)
```
