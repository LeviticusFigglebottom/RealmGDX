# RES 1231_182152_weapons-p5c_gt7
- **in work, 8 to go**, GT7, 2026-12-31 18:28 UTC. claude/prod-weapons-p4 6333e78fd. **Taken by GT7, 18:23 UTC: test_gear_on_back, test_gear_between_ticks, test_arms_worn, test_at_ease, test_bow_on_his_back, test_shoulder_closed, test_climb_out, test_weapon_fit, test_every_script_loads.** What is not named here is not mine.
- Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME per run, up to 3 jobs beside; extensions built from the branch's own sources.
- **0 green, 1 red.** SCRIPT ERROR lines: 0. Orphan or leak lines: 0 suites.

## Red
- `test_gear_on_back` rc 1, 141 s, 0 SCRIPT ERROR, peak 3546 MB, 1 beside at start
    - [FAIL] GB1 :: crossbow_and_heater, halt, arms_hip arming_sword: 9.1 cm off at the nearest (tick 140)
    - [FAIL] GB1 :: crossbow_and_heater, trot, arms_hip arming_sword: 9.8 cm off at the nearest (tick 50)
    - [FAIL] GB1 :: crossbow_and_heater, gallop, arms_hip arming_sword: 9.3 cm off at the nearest (tick 95)
    - [FAIL] GB2 :: crossbow, sit, stow_back recurve_bow: its middle 14.4 cm off (tick 15), socket (0.0, 0.21, 0.04)
    - [FAIL] GB1 :: crossbow_and_kite_cloak, run, arms_hip arming_sword: 7.6 cm off at the nearest (tick 145)
    - [FAIL] GB1 :: crossbow_and_kite_cloak, sprint, arms_hip arming_sword: 8.1 cm off at the nearest (tick 20)
    - [FAIL] GB1 :: crossbow_and_kite_cloak, sneak, arms_hip arming_sword: 8.0 cm off at the nearest (tick 90)
    - [FAIL] GB1 :: crossbow_and_kite_cloak, sneak, stow_hip arming_sword: 6.8 cm off at the nearest (tick 125)
    - [FAIL] GB2 :: crossbow_and_kite_cloak, sit, shield_back kite_shield: its middle 12.8 cm off (tick 20), socket (0.39, 0.08, 0.04)
    - [FAIL] GB1 :: crossbow_and_kite_cloak, swim, arms_hip arming_sword: 7.4 cm off at the nearest (tick 35)
    - [FAIL] GB1 :: crossbow_and_kite_cloak, halt, arms_hip arming_sword: 11.9 cm off at the nearest (tick 65)
    - [FAIL] GB1 :: crossbow_and_kite_cloak, halt, stow_hip arming_sword: 8.2 cm off at the nearest (tick 140)
    - [FAIL] GB1 :: crossbow_and_kite_cloak, trot, arms_hip arming_sword: 12.7 cm off at the nearest (tick 50)
    - [FAIL] GB1 :: crossbow_and_kite_cloak, trot, stow_hip arming_sword: 8.7 cm off at the nearest (tick 50)

## Green
| suite | commit | verdict | s | peak GB | orphan or leak lines |
|---|---|---|---|---|---|
none yet
