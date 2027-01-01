# Result 0101_133646_motion-kit6-p8_gt6 (part, 2 to come, by GT6)
- branch: claude/prod-motion-kitseat-p8 @ 92d96d53; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **0 pass, 1 red, 2 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

taken by GT6: suites table_gear_on_back, test_kit_rider, test_board_air, 13:38 UTC. **What is not named here is free.**

**table_gear_on_back on 92d96d53: 27 red, 6 NEW, all in the saddle; 20 on 96d9333e before it.** Every shield without a bow beneath is right again, and so is the short man's bow.

| NEW, GB2, allowed 12 cm | halt | trot | gallop |
|---|---|---|---|
| bow and kite, the kite's middle | 16.8 (26.8 on 96d9333e, 12.8 on 285e6430) | 15.9 (23.6, 12.0) | 16.0 (14.9, 12.1) |
| crossbow, kite and cloak: the thing beneath, `arms_back recurve_bow` | 12.4 | 14.8 | 13.9 |

The second line is new altogether: the thing under the board now stands off him in the saddle. On foot nothing has changed.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| table_gear_on_back [--fixed-fps 60] | 92d96d53 | **FAIL** rc=1 | 215 | 3.9 | 0 |

**table_gear_on_back [--fixed-fps 60]** @ 92d96d53 (rc=1, 215 s)
```
  [FAIL] GB2 :: crossbow_and_kite_cloak, sit, shield_back kite_shield: its middle 14.6 cm off (tick 20), socket (0.39, 0.08, 0.07) (known: 14.6, before 12.8)
  [FAIL] NEW GB2 :: crossbow_and_kite_cloak, halt, arms_back recurve_bow: its middle 12.4 cm off (tick 5), socket (0.0, 0.01, 0.0)
  [FAIL] NEW GB2 :: crossbow_and_kite_cloak, trot, arms_back recurve_bow: its middle 14.8 cm off (tick 135), socket (0.0, 0.0, 0.0)
  [FAIL] NEW GB2 :: crossbow_and_kite_cloak, gallop, arms_back recurve_bow: its middle 13.9 cm off (tick 50), socket (0.0, 0.0, 0.0)
  [FAIL] GB2 :: kite_cloak, sit, shield_back kite_shield: its middle 14.6 cm off (tick 20), socket (0.39, 0.08, 0.07) (known: 14.6, before 12.8)
  [FAIL] GB1 :: heater_cloak, walk, stow_hip arming_sword: 6.8 cm off at the nearest (tick 125) (known: 6.8, before 0.0)
  [FAIL] GB1 :: heater_cloak, back, stow_hip arming_sword: 6.4 cm off at the nearest (tick 75) (known: 6.4, before 0.0)
  [FAIL] GB2 :: heater_cloak, sit, shield_back heater_shield: its middle 12.5 cm off (tick 20), socket (0.35, -0.06, 0.01) (known: 12.5, before 0.0)
  [FAIL] GB2 :: heater_short, sit, shield_back heater_shield: its middle 14.8 cm off (tick 30), socket (0.4, -0.02, -0.01) (known: 14.8, before 14.8)
  [FAIL] GB2 :: heater_short, gallop, shield_back heater_shield: its middle 12.5 cm off (tick 235), socket (0.0, 0.0, 0.03) (known: 12.5, before 12.5)
  [FAIL] GB2 :: spear_heater, sit, shield_back heater_shield: its middle 12.6 cm off (tick 5), socket (0.0, 0.08, 0.01) (known: 12.6, before 0.0)
  [FAIL] GB2 :: spear_heater, swim, shield_back heater_shield: its middle 17.3 cm off (tick 35), socket (0.0, 0.0, -0.03) (known: 17.3, before 14.4)
  [FAIL] GB2 :: bow_and_kite, stand, shield_back kite_shield: its middle 13.1 cm off (tick 145), socket (0.0, 0.0, -0.01) (known: 13.1, before 15.9)
  [FAIL] GB2 :: bow_and_kite, walk, shield_back kite_shield: its middle 14.8 cm off (tick 110), socket (0.0, 0.0, 0.0) (known: 14.8, before 16.3)
  [FAIL] GB2 :: bow_and_kite, run, shield_back kite_shield: its middle 18.9 cm off (tick 0), socket (0.0, 0.0, -0.01) (known: 18.9, before 21.0)
  [FAIL] GB4 :: bow_and_kite, run, shield_back kite_shield: its middle 22.1 cm from his back (known: 22.1, before 24.4)
  [FAIL] GB2 :: bow_and_kite, sprint, shield_back kite_shield: its middle 12.2 cm off (tick 55), socket (0.0, 0.0, 0.0) (known: 12.2, before 15.2)
  [FAIL] GB2 :: bow_and_kite, back, shield_back kite_shield: its middle 15.1 cm off (tick 0), socket (0.0, 0.0, -0.01) (known: 15.1, before 16.7)
  [FAIL] GB2 :: bow_and_kite, crouch, shield_back kite_shield: its middle 12.8 cm off (tick 90), socket (0.0, 0.04, 0.0) (known: 12.8, before 14.7)
  [FAIL] GB2 :: bow_and_kite, sneak, shield_back kite_shield: its middle 12.9 cm off (tick 130), socket (0.0, 0.06, 0.0) (known: 12.9, before 14.6)
  [FAIL] GB2 :: bow_and_kite, sit, shield_back kite_shield: its middle 15.0 cm off (tick 35), socket (0.4, 0.15, 0.04) (known: 15.0, before 25.2)
  [FAIL] GB2 :: bow_and_kite, fall, shield_back kite_shield: its middle 12.0 cm off (tick 5), socket (0.0, 0.0, 0.0) (known: 12.0, before 14.6)
  [FAIL] GB2 :: bow_and_kite, swim, shield_back kite_shield: its middle 15.0 cm off (tick 30), socket (0.0, 0.0, 0.0) (known: 15.0, before 16.2)
  [FAIL] NEW GB2 :: bow_and_kite, halt, shield_back kite_shield: its middle 16.8 cm off (tick 10), socket (0.4, -0.04, -0.02)
  [FAIL] NEW GB2 :: bow_and_kite, trot, shield_back kite_shield: its middle 15.9 cm off (tick 60), socket (0.4, -0.15, -0.01)
  [FAIL] NEW GB2 :: bow_and_kite, gallop, shield_back kite_shield: its middle 16.0 cm off (tick 65), socket (0.4, -0.16, -0.01)
  [FAIL] GB2 :: dane_and_heater, sit, shield_back heater_shield: its middle 13.6 cm off (tick 35), socket (0.37, 0.01, 0.01) (known: 13.6, before 0.0)
GEAR ON BACK: 1295 checks, 27 failed
```

table_gear_on_back [--fixed-fps 60] @ 92d96d53, lines asked for:
```
  [FAIL] NEW GB2 :: crossbow_and_kite_cloak, halt, arms_back recurve_bow: its middle 12.4 cm off (tick 5), socket (0.0, 0.01, 0.0)
  [FAIL] NEW GB2 :: crossbow_and_kite_cloak, trot, arms_back recurve_bow: its middle 14.8 cm off (tick 135), socket (0.0, 0.0, 0.0)
  [FAIL] NEW GB2 :: crossbow_and_kite_cloak, gallop, arms_back recurve_bow: its middle 13.9 cm off (tick 50), socket (0.0, 0.0, 0.0)
  [FAIL] NEW GB2 :: bow_and_kite, halt, shield_back kite_shield: its middle 16.8 cm off (tick 10), socket (0.4, -0.04, -0.02)
  [FAIL] NEW GB2 :: bow_and_kite, trot, shield_back kite_shield: its middle 15.9 cm off (tick 60), socket (0.4, -0.15, -0.01)
  [FAIL] NEW GB2 :: bow_and_kite, gallop, shield_back kite_shield: its middle 16.0 cm off (tick 65), socket (0.4, -0.16, -0.01)
GEAR ON BACK: 1295 checks, 27 failed
```
