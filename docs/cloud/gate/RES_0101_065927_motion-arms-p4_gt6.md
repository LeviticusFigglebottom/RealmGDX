# Result 0101_065927_motion-arms-p4_gt6 (FINAL, complete, by GT6)
- branch: claude/prod-motion-arms-p4 @ aff69966; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **5 pass, 1 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

taken by GT6: suites test_arm_clear, test_at_ease, test_figures, test_hand_grip, test_shoulder_closed, test_weapon_fit, 07:42 UTC; all begun before the newer request 0101_081704_motion-arms3-p4 (8484f8f7, GT10) was seen, so they end here.

**test_at_ease on aff69966: ten rows red, every one while he runs or sprints, which is what this commit changes** (the suite was green in the earlier runs on the hub; the commit before this one was not run):
- **the left hand jumps when he draws on the run** (4 rows, 15.4 to 17.6 cm in one tick, tick 13 on the small one and tick 5 in the robe): arming sword with heater, flanged mace with round shield, rondel dagger with tower shield, falchion with buckler. Read, not tried: `free_w * (1.0 - pumps)` in `_stance` and `runs` in `_base` both take the left arm, and `pumps` goes to nothing in the tick in which `ready_w` or the stance changes;
- **the left hand is 1.1 to 1.4 cm off the hilt** with flanged mace and round shield (4 rows: small, tall, robe at a run; robe at a sprint);
- **an arm goes 0.3 to 0.4 cm into the shield on his back** with falchion and buckler (2 rows, small).

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_arm_clear | aff69966 | pass | 46 | 3.7 | 0 |
| test_at_ease [--fixed-fps 60] | aff69966 | **FAIL** rc=1 | 176 | 3.8 | 0 |
| test_figures | aff69966 | pass | 38 | 3.6 | 0 |
| test_hand_grip [--fixed-fps 60] | aff69966 | pass | 52 | 3.8 | 0 |
| test_shoulder_closed | aff69966 | pass | 349 | 3.8 | 0 |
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
