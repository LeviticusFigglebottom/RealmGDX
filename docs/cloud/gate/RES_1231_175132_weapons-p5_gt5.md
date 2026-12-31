# Result 1231_175132_weapons-p5_gt5 (final, 18:04 UTC, by GT5; 1 of 1)
- taken by GT5, 2026-12-31 17:52 UTC
- branch: claude/prod-weapons-p4 @ 2cbd6b0c; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, up to 2 other jobs beside

| suite | verdict | seconds | peak GB | SCRIPT ERROR | orphan/leak lines |
|---|---|---|---|---|---|
| test_gear_on_back | **red** (exit 1) | 193 | 3.5 | 0 | 0 |

### test_gear_on_back: failing lines
```
  [FAIL] GB1 :: heater, halt, arms_hip arming_sword: 9.1 cm off at the nearest (tick 140)
  [FAIL] GB1 :: heater, trot, arms_hip arming_sword: 9.8 cm off at the nearest (tick 50)
  [FAIL] GB1 :: heater, gallop, arms_hip arming_sword: 9.3 cm off at the nearest (tick 95)
  [FAIL] GB1 :: round, halt, arms_hip arming_sword: 9.1 cm off at the nearest (tick 140)
  [FAIL] GB1 :: round, trot, arms_hip arming_sword: 9.8 cm off at the nearest (tick 50)
  [FAIL] GB1 :: round, gallop, arms_hip arming_sword: 9.3 cm off at the nearest (tick 95)
  [FAIL] GB1 :: kite_cloak, run, arms_hip arming_sword: 7.6 cm off at the nearest (tick 145)
  [FAIL] GB1 :: kite_cloak, sprint, arms_hip arming_sword: 8.1 cm off at the nearest (tick 20)
  [FAIL] GB1 :: kite_cloak, sneak, arms_hip arming_sword: 8.0 cm off at the nearest (tick 90)
  [FAIL] GB1 :: kite_cloak, sneak, stow_hip arming_sword: 6.8 cm off at the nearest (tick 125)
  [FAIL] GB2 :: kite_cloak, sit, shield_back kite_shield: its middle 12.8 cm off (tick 20), socket (0.39, 0.08, 0.04)
  [FAIL] GB1 :: kite_cloak, swim, arms_hip arming_sword: 7.4 cm off at the nearest (tick 35)
  [FAIL] GB1 :: kite_cloak, halt, arms_hip arming_sword: 11.9 cm off at the nearest (tick 65)
  [FAIL] GB1 :: kite_cloak, halt, stow_hip arming_sword: 8.2 cm off at the nearest (tick 140)
  [FAIL] GB1 :: kite_cloak, trot, arms_hip arming_sword: 12.7 cm off at the nearest (tick 50)
  [FAIL] GB1 :: kite_cloak, trot, stow_hip arming_sword: 8.7 cm off at the nearest (tick 50)
  [FAIL] GB1 :: kite_cloak, gallop, arms_hip arming_sword: 12.0 cm off at the nearest (tick 30)
  [FAIL] GB1 :: kite_cloak, gallop, stow_hip arming_sword: 8.5 cm off at the nearest (tick 95)
  [FAIL] GB1 :: heater_cloak, run, arms_hip arming_sword: 9.2 cm off at the nearest (tick 145)
  [FAIL] GB1 :: heater_cloak, sprint, arms_hip arming_sword: 9.7 cm off at the nearest (tick 20)
  [FAIL] GB1 :: heater_cloak, sneak, arms_hip arming_sword: 7.9 cm off at the nearest (tick 90)
  [FAIL] GB1 :: heater_cloak, sneak, stow_hip arming_sword: 8.3 cm off at the nearest (tick 130)
  [FAIL] GB1 :: heater_cloak, swim, arms_hip arming_sword: 9.4 cm off at the nearest (tick 35)
  [FAIL] GB1 :: heater_cloak, halt, arms_hip arming_sword: 11.9 cm off at the nearest (tick 65)
  [FAIL] GB1 :: heater_cloak, halt, stow_hip arming_sword: 9.8 cm off at the nearest (tick 140)
  [FAIL] GB1 :: heater_cloak, trot, arms_hip arming_sword: 13.1 cm off at the nearest (tick 50)
  [FAIL] GB1 :: heater_cloak, trot, stow_hip arming_sword: 10.3 cm off at the nearest (tick 50)
  [FAIL] GB1 :: heater_cloak, gallop, arms_hip arming_sword: 13.5 cm off at the nearest (tick 50)
  [FAIL] GB1 :: heater_cloak, gallop, stow_hip arming_sword: 10.0 cm off at the nearest (tick 95)
  [FAIL] GB1 :: kite_tall_plate, halt, arms_hip arming_sword: 6.2 cm off at the nearest (tick 145)
  [FAIL] GB1 :: kite_tall_plate, trot, arms_hip arming_sword: 6.2 cm off at the nearest (tick 80)
  [FAIL] GB1 :: kite_tall_plate, gallop, arms_hip arming_sword: 6.6 cm off at the nearest (tick 50)
  [FAIL] GB2 :: heater_short, sit, shield_back heater_shield: its middle 14.8 cm off (tick 30), socket (0.4, -0.02, -0.01)
  [FAIL] GB1 :: heater_short, halt, arms_hip arming_sword: 7.4 cm off at the nearest (tick 145)
  [FAIL] GB1 :: heater_short, trot, arms_hip arming_sword: 7.9 cm off at the nearest (tick 50)
  [FAIL] GB2 :: heater_short, gallop, shield_back heater_shield: its middle 12.6 cm off (tick 160), socket (0.0, 0.0, 0.03)
  [FAIL] GB1 :: heater_short, gallop, arms_hip arming_sword: 8.3 cm off at the nearest (tick 100)
  [FAIL] GB1 :: buckler, halt, arms_hip arming_sword: 9.1 cm off at the nearest (tick 140)
  [FAIL] GB1 :: buckler, trot, arms_hip arming_sword: 9.8 cm off at the nearest (tick 50)
  [FAIL] GB1 :: buckler, gallop, arms_hip arming_sword: 9.3 cm off at the nearest (tick 95)
```
