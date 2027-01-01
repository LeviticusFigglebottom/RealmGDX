# Result 0101_081704_motion-arms3-p4_gt10 (FINAL, complete, by GT10)
- branch: claude/prod-motion-arms-p4 @ 8484f8f7; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **9 suites green, 1 red at the first run, 0 runs to come** (repeats and base runs are not counted); SCRIPT ERROR lines: 0; leak or orphan lines: 0

**Taken by GT10, 08:18 UTC: test_run_arms, test_arm_clear, test_at_ease, test_figures, test_hand_grip, test_shoulder_closed, test_weapon_fit, test_bow_draw_pose, test_windup_pose_face, test_every_script_loads.** What is not named here is free.
test_at_ease: red twice. It was red on 277c4c8e24 as well, in other rows (RES_0101_072044_weapons-scab2-p4_gt10).

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_run_arms [--fixed-fps 60] | 8484f8f7 | pass | 46 | 3.7 | 0 |
| test_arm_clear | 8484f8f7 | pass | 64 | 3.7 | 0 |
| test_at_ease [--fixed-fps 60] | 8484f8f7 | **FAIL** rc=1 | 219 | 3.8 | 0 |
| test_figures | 8484f8f7 | pass | 46 | 3.6 | 0 |
| test_hand_grip [--fixed-fps 60] | 8484f8f7 | pass | 64 | 3.8 | 0 |
| test_shoulder_closed | 8484f8f7 | pass | 429 | 3.9 | 0 |
| test_weapon_fit [--fixed-fps 60] | 8484f8f7 | pass | 60 | 3.8 | 0 |
| test_bow_draw_pose | 8484f8f7 | pass | 44 | 3.7 | 0 |
| test_windup_pose_face | 8484f8f7 | pass | 64 | 3.7 | 0 |
| test_every_script_loads | 8484f8f7 | pass | 142 | 3.6 | 0 |
| test_at_ease (once more) [--fixed-fps 60] | 8484f8f7 | **FAIL** rc=1 | 217 | 3.8 | 0 |

**test_at_ease [--fixed-fps 60]** @ 8484f8f7 (rc=1, 219 s)
```
  [FAIL] small, arming_sword heater_shield: run, he draws: the left hand does not jump -- 16.9 cm in a tick (tick 13, reach 0.23)
  [FAIL] small, flanged_mace round_shield: run, he draws: the left hand does not jump -- 16.7 cm in a tick (tick 13, reach 0.23)
  [FAIL] small, rondel_dagger tower_shield: run, he draws: the left hand does not jump -- 17.6 cm in a tick (tick 13, reach 0.23)
  [FAIL] small, recurve_bow : run, he puts away: the right hand does not jump -- 15.4 cm in a tick (tick 2, reach -1.00)
  [FAIL] small: run: the left hand goes round the hilt -- 1.1 cm between (flanged_mace round_shield)
  [FAIL] small: run: no arm goes through what is on the back -- 0.3 cm in (falchion buckler, shield_back)
  [FAIL] small: sprint: no arm goes through what is on the back -- 0.4 cm in (falchion buckler, shield_back)
  [FAIL] tall, recurve_bow : run, he puts away: the right hand does not jump -- 18.8 cm in a tick (tick 2, reach -1.00)
  [FAIL] tall: run: the left hand goes round the hilt -- 1.4 cm between (flanged_mace round_shield)
  [FAIL] plate, recurve_bow : run, he puts away: the right hand does not jump -- 18.8 cm in a tick (tick 2, reach -1.00)
  [FAIL] robe, falchion buckler: run, he draws: the left hand does not jump -- 15.4 cm in a tick (tick 5, reach 0.10)
  [FAIL] robe, recurve_bow : run, he puts away: the right hand does not jump -- 16.3 cm in a tick (tick 2, reach -1.00)
  [FAIL] robe: run: the left hand goes round the hilt -- 1.1 cm between (flanged_mace round_shield)
  [FAIL] robe: sprint: the left hand goes round the hilt -- 1.2 cm between (flanged_mace round_shield)
```

**test_at_ease (once more) [--fixed-fps 60]** @ 8484f8f7 (rc=1, 217 s)
```
  [FAIL] small, arming_sword heater_shield: run, he draws: the left hand does not jump -- 16.9 cm in a tick (tick 13, reach 0.23)
  [FAIL] small, flanged_mace round_shield: run, he draws: the left hand does not jump -- 16.7 cm in a tick (tick 13, reach 0.23)
  [FAIL] small, rondel_dagger tower_shield: run, he draws: the left hand does not jump -- 17.6 cm in a tick (tick 13, reach 0.23)
  [FAIL] small, recurve_bow : run, he puts away: the right hand does not jump -- 15.4 cm in a tick (tick 2, reach -1.00)
  [FAIL] small: run: the left hand goes round the hilt -- 1.1 cm between (flanged_mace round_shield)
  [FAIL] small: run: no arm goes through what is on the back -- 0.3 cm in (falchion buckler, shield_back)
  [FAIL] small: sprint: no arm goes through what is on the back -- 0.4 cm in (falchion buckler, shield_back)
  [FAIL] tall, recurve_bow : run, he puts away: the right hand does not jump -- 18.8 cm in a tick (tick 2, reach -1.00)
  [FAIL] tall: run: the left hand goes round the hilt -- 1.4 cm between (flanged_mace round_shield)
  [FAIL] plate, recurve_bow : run, he puts away: the right hand does not jump -- 18.8 cm in a tick (tick 2, reach -1.00)
  [FAIL] robe, falchion buckler: run, he draws: the left hand does not jump -- 15.4 cm in a tick (tick 5, reach 0.10)
  [FAIL] robe, recurve_bow : run, he puts away: the right hand does not jump -- 16.3 cm in a tick (tick 2, reach -1.00)
  [FAIL] robe: run: the left hand goes round the hilt -- 1.1 cm between (flanged_mace round_shield)
  [FAIL] robe: sprint: the left hand goes round the hilt -- 1.2 cm between (flanged_mace round_shield)
```
