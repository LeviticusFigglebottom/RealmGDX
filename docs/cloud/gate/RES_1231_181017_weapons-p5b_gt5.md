# Result 1231_181017_weapons-p5b_gt5 (final, 18:31 UTC, by GT5; 2 of 2)
- taken by GT5, 2026-12-31 18:14 UTC
- branch: claude/prod-weapons-p4 @ 1154ca3b; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, up to 2 other jobs beside

| suite | verdict | seconds | peak GB | SCRIPT ERROR | orphan/leak lines |
|---|---|---|---|---|---|
| test_gear_between_ticks | **red** (exit 1) | 52 | 3.5 | 0 | 0 |
| test_gear_on_back | **red** (exit 1) | 235 | 3.5 | 0 | 0 |



### test_gear_between_ticks: failing lines
```
  [FAIL] GT1 :: his arms change, arms_back: 4.3 cm off (Weapon_great_dane_axe, not in the list)
  [FAIL] GT1 :: his arms change, arms_hip: 4.5 cm off (Scabbard, not in the list)
  [FAIL] GT1 :: is set down elsewhere, arms_back: 4.6 cm off (Weapon_great_dane_axe)
  [FAIL] GT1 :: is set down elsewhere, shield_back: 4.6 cm off (Shield_heater_shield)
  [FAIL] GT1 :: is set down elsewhere, arms_hip: 4.6 cm off (Scabbard)
  [FAIL] GT1 :: is set down elsewhere, stow_hip: 4.6 cm off (Weapon_arming_sword)
  [FAIL] GT1 :: seen through his own eyes and back, arms_back: 4.6 cm off (Weapon_great_dane_axe)
  [FAIL] GT1 :: seen through his own eyes and back, shield_back: 4.6 cm off (Shield_heater_shield)
  [FAIL] GT1 :: seen through his own eyes and back, arms_hip: 4.6 cm off (Scabbard)
  [FAIL] GT1 :: seen through his own eyes and back, stow_hip: 4.6 cm off (Weapon_arming_sword)
```

### test_gear_on_back: failing lines
```
  [FAIL] GB1 :: crossbow_and_heater, stand, shield_back heater_shield: 24.3 cm off at the nearest (tick 5)
  [FAIL] GB2 :: crossbow_and_heater, stand, shield_back heater_shield: its middle 52.3 cm off (tick 0), socket (0.0, 0.0, 0.01)
  [FAIL] GB1 :: crossbow_and_heater, walk, shield_back heater_shield: 22.7 cm off at the nearest (tick 45)
  [FAIL] GB2 :: crossbow_and_heater, walk, shield_back heater_shield: its middle 52.3 cm off (tick 0), socket (0.0, 0.0, 0.01)
  [FAIL] GB1 :: crossbow_and_heater, run, shield_back heater_shield: 24.3 cm off at the nearest (tick 70)
  [FAIL] GB2 :: crossbow_and_heater, run, shield_back heater_shield: its middle 56.9 cm off (tick 0), socket (0.0, 0.0, -0.03)
  [FAIL] GB1 :: crossbow_and_heater, sprint, shield_back heater_shield: 24.3 cm off at the nearest (tick 60)
  [FAIL] GB2 :: crossbow_and_heater, sprint, shield_back heater_shield: its middle 52.3 cm off (tick 100), socket (0.0, 0.0, 0.01)
  [FAIL] GB1 :: crossbow_and_heater, back, shield_back heater_shield: 23.4 cm off at the nearest (tick 40)
  [FAIL] GB2 :: crossbow_and_heater, back, shield_back heater_shield: its middle 52.3 cm off (tick 75), socket (0.0, 0.0, 0.01)
  [FAIL] GB1 :: crossbow_and_heater, crouch, shield_back heater_shield: 24.3 cm off at the nearest (tick 10)
  [FAIL] GB2 :: crossbow_and_heater, crouch, shield_back heater_shield: its middle 52.3 cm off (tick 105), socket (0.0, 0.0, 0.01)
  [FAIL] GB1 :: crossbow_and_heater, sneak, shield_back heater_shield: 24.3 cm off at the nearest (tick 45)
  [FAIL] GB2 :: crossbow_and_heater, sneak, shield_back heater_shield: its middle 52.3 cm off (tick 45), socket (0.0, 0.0, 0.01)
  [FAIL] GB1 :: crossbow_and_heater, sit, shield_back heater_shield: 33.7 cm off at the nearest (tick 100)
  [FAIL] GB2 :: crossbow_and_heater, sit, shield_back heater_shield: its middle 52.3 cm off (tick 0), socket (0.0, 0.0, 0.01)
  [FAIL] GB1 :: crossbow_and_heater, fall, shield_back heater_shield: 24.0 cm off at the nearest (tick 5)
  [FAIL] GB2 :: crossbow_and_heater, fall, shield_back heater_shield: its middle 52.3 cm off (tick 0), socket (0.0, 0.0, 0.01)
  [FAIL] GB1 :: crossbow_and_heater, swim, shield_back heater_shield: 24.1 cm off at the nearest (tick 10)
  [FAIL] GB2 :: crossbow_and_heater, swim, shield_back heater_shield: its middle 52.3 cm off (tick 35), socket (0.0, 0.0, 0.01)
  [FAIL] GB1 :: crossbow_and_heater, halt, shield_back heater_shield: 23.7 cm off at the nearest (tick 90)
  [FAIL] GB2 :: crossbow_and_heater, halt, shield_back heater_shield: its middle 52.3 cm off (tick 95), socket (0.0, 0.0, 0.01)
  [FAIL] GB1 :: crossbow_and_heater, halt, arms_hip arming_sword: 9.1 cm off at the nearest (tick 140)
  [FAIL] GB1 :: crossbow_and_heater, trot, shield_back heater_shield: 24.3 cm off at the nearest (tick 75)
  [FAIL] GB2 :: crossbow_and_heater, trot, shield_back heater_shield: its middle 52.3 cm off (tick 100), socket (0.0, 0.0, 0.01)
  [FAIL] GB1 :: crossbow_and_heater, trot, arms_hip arming_sword: 9.8 cm off at the nearest (tick 50)
  [FAIL] GB1 :: crossbow_and_heater, gallop, shield_back heater_shield: 24.3 cm off at the nearest (tick 150)
  [FAIL] GB2 :: crossbow_and_heater, gallop, shield_back heater_shield: its middle 52.3 cm off (tick 260), socket (0.0, 0.0, 0.01)
  [FAIL] GB1 :: crossbow_and_heater, gallop, arms_hip arming_sword: 9.3 cm off at the nearest (tick 95)
  [FAIL] GB2 :: crossbow_and_kite_cloak, stand, shield_back kite_shield: its middle 50.8 cm off (tick 0), socket (0.0, 0.0, 0.01)
  [FAIL] GB2 :: crossbow_and_kite_cloak, walk, shield_back kite_shield: its middle 50.7 cm off (tick 0), socket (0.0, 0.0, 0.01)
  [FAIL] GB2 :: crossbow_and_kite_cloak, run, shield_back kite_shield: its middle 50.7 cm off (tick 0), socket (0.0, 0.0, 0.01)
  [FAIL] GB1 :: crossbow_and_kite_cloak, run, arms_hip arming_sword: 7.6 cm off at the nearest (tick 145)
  [FAIL] GB2 :: crossbow_and_kite_cloak, sprint, shield_back kite_shield: its middle 50.7 cm off (tick 20), socket (0.0, 0.0, 0.01)
  [FAIL] GB1 :: crossbow_and_kite_cloak, sprint, arms_hip arming_sword: 8.1 cm off at the nearest (tick 20)
  [FAIL] GB2 :: crossbow_and_kite_cloak, back, shield_back kite_shield: its middle 50.7 cm off (tick 30), socket (0.0, 0.0, 0.01)
  [FAIL] GB2 :: crossbow_and_kite_cloak, crouch, shield_back kite_shield: its middle 50.8 cm off (tick 115), socket (0.0, 0.0, 0.01)
  [FAIL] GB2 :: crossbow_and_kite_cloak, sneak, shield_back kite_shield: its middle 51.0 cm off (tick 125), socket (0.0, 0.01, 0.01)
  [FAIL] GB1 :: crossbow_and_kite_cloak, sneak, arms_hip arming_sword: 8.1 cm off at the nearest (tick 90)
  [FAIL] GB1 :: crossbow_and_kite_cloak, sneak, stow_hip arming_sword: 6.8 cm off at the nearest (tick 125)
```
