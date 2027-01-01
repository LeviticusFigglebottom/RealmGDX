# Result 0101_065927_motion-arms-p4_gt6 (part, 1 to come, by GT6)
- branch: claude/prod-motion-arms-p4 @ aff69966; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **4 pass, 1 red, 1 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

taken by GT6: suites test_arm_clear, test_at_ease, test_figures, test_hand_grip, test_shoulder_closed, test_weapon_fit, 07:42 UTC. **What is not named here is free.**

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_arm_clear | aff69966 | pass | 46 | 3.7 | 0 |
| test_at_ease [--fixed-fps 60] | aff69966 | **FAIL** rc=1 | 176 | 3.8 | 0 |
| test_figures | aff69966 | pass | 38 | 3.6 | 0 |
| test_hand_grip [--fixed-fps 60] | aff69966 | pass | 52 | 3.8 | 0 |
| test_weapon_fit [--fixed-fps 60] | aff69966 | pass | 50 | 3.8 | 0 |

**test_at_ease [--fixed-fps 60]** @ aff69966 (rc=1, 176 s)
```
  [FAIL] small, arming_sword heater_shield: run, he draws: the left hand does not jump -- 16.9 cm in a tick (tick 13, reach 0.23)
  [FAIL] small, flanged_mace round_shield: run, he draws: the left hand does not jump -- 16.7 cm in a tick (tick 13, reach 0.23)
  [FAIL] small, rondel_dagger tower_shield: run, he draws: the left hand does not jump -- 17.6 cm in a tick (tick 13, reach 0.23)
  [FAIL] small: run: the left hand goes round the hilt -- 1.1 cm between (flanged_mace round_shield)
  [FAIL] small: run: no arm goes through what is on the back -- 0.3 cm in (falchion buckler, shield_back)
  [FAIL] small: sprint: no arm goes through what is on the back -- 0.4 cm in (falchion buckler, shield_back)
  [FAIL] tall: run: the left hand goes round the hilt -- 1.4 cm between (flanged_mace round_shield)
  [FAIL] robe, falchion buckler: run, he draws: the left hand does not jump -- 15.4 cm in a tick (tick 5, reach 0.10)
  [FAIL] robe: run: the left hand goes round the hilt -- 1.1 cm between (flanged_mace round_shield)
  [FAIL] robe: sprint: the left hand goes round the hilt -- 1.2 cm between (flanged_mace round_shield)
```
