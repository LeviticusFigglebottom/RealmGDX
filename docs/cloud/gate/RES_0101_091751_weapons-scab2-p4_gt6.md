# Result 0101_091751_weapons-scab2-p4_gt6 (part, 1 to come, by GT6)
- branch: claude/prod-weapons-scab2 @ 67e29cfa; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **1 pass, 1 red, 1 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

taken by GT6: suites table_gear_on_back, and since 09:34 UTC test_board_air, test_gear_on_back, 09:19 UTC. **What is not named here is free.**

**table_gear_on_back on 67e29cfa: 0 new rows. 26 red, every one of them known by its number in the table,** and 6 open ones of GB6 named as known. The suite still ends with rc 1, because known rows count as failed.
What it holds as known now and did not before: kite over cloak seated 14.6 (before 12.8) and galloping 12.8, heater over cloak seated 12.5, its sword 6.8 walking and 6.4 lying, spear with heater seated 12.6 and swimming 17.3 (before 14.4), dane axe with heater seated 13.6. Better than before: every row of bow and kite (running 18.9 from 21.0, seated 15.0 from 25.2). This is feaf9bd9's hang, without a2762502's upper edge.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| table_gear_on_back [--fixed-fps 60] | 67e29cfa | **FAIL** rc=1 | 219 | 3.7 | 0 |
| test_board_air [--fixed-fps 60] | 67e29cfa | pass | 72 | 3.7 | 0 |

**table_gear_on_back [--fixed-fps 60]** @ 67e29cfa (rc=1, 219 s)
```
  [FAIL] GB2 :: crossbow_and_kite_cloak, sit, shield_back kite_shield: its middle 14.6 cm off (tick 20), socket (0.39, 0.08, 0.07) (known: 14.6, before 12.8)
  [FAIL] GB2 :: crossbow_and_kite_cloak, gallop, shield_back kite_shield: its middle 12.8 cm off (tick 95), socket (0.0, 0.01, 0.01) (known: 12.8, before 0.0)
  [FAIL] GB2 :: kite_cloak, sit, shield_back kite_shield: its middle 14.6 cm off (tick 20), socket (0.39, 0.08, 0.07) (known: 14.6, before 12.8)
  [FAIL] GB2 :: kite_cloak, gallop, shield_back kite_shield: its middle 12.8 cm off (tick 95), socket (0.0, 0.01, 0.01) (known: 12.8, before 0.0)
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
  [FAIL] GB2 :: bow_and_kite, halt, shield_back kite_shield: its middle 12.8 cm off (tick 0), socket (0.0, 0.0, 0.0) (known: 12.8, before 15.4)
  [FAIL] GB2 :: bow_and_kite, trot, shield_back kite_shield: its middle 12.0 cm off (tick 75), socket (0.0, 0.0, 0.0) (known: 12.0, before 14.7)
  [FAIL] GB2 :: bow_and_kite, gallop, shield_back kite_shield: its middle 12.1 cm off (tick 290), socket (0.0, 0.0, 0.0) (known: 12.1, before 15.1)
  [FAIL] GB2 :: dane_and_heater, sit, shield_back heater_shield: its middle 13.6 cm off (tick 35), socket (0.37, 0.01, 0.01) (known: 13.6, before 0.0)
GEAR ON BACK: 1294 checks, 26 failed
```

table_gear_on_back [--fixed-fps 60] @ 67e29cfa, lines asked for:
```
GEAR ON BACK: 1294 checks, 26 failed
```
