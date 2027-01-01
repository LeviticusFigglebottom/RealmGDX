# Result 0101_124653_weapons-kitseat-p4_gt6 (FINAL, complete, by GT6)
- branch: claude/prod-motion-kitseat-p8 @ 96d9333e; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **0 pass, 3 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

taken by GT6: suites table_gear_on_back, test_gear_on_back, test_board_air, 12:49 UTC. **What is not named here is free.**

**table_gear_on_back on 96d9333e: 41 red, 20 of them NEW (0 on MOTION's 285e6430, where 26 known ones were). All twenty are on horseback: halt, trot and gallop; on foot nothing has changed.** The socket has risen by 14 to 26 cm at those ticks:

| what | halt | trot | gallop | allowed |
|---|---|---|---|---|
| bow and kite, the kite's middle | **26.8** (was 12.8) | **23.6** (was 12.0) | 14.9 (was 12.1) | 12 |
| the same, from his back (GB4) | **31.3** | **26.9** | | 20 |
| spear and heater | 16.2 | 14.0 | 16.6 | 12 |
| heater on the short man | 16.3 | 12.5 | (known) | 12 |
| kite, tall man in plate | 14.6 | 14.6 | 14.4 | 12 |
| kite over cloak, with and without crossbow | 14.0 | 13.5 | 15.0 (was 12.8) | 12 |
| short man's bow alone | 13.9 | | | 12 |

So where the kit is lifted off the horse it also goes off his back, most of all the shield over a bow. Seated on the ground (sit) the rows are as they were.

**test_gear_on_back (the short one) on 96d9333e is red in two rows of the same kind, at a gallop:** the kite on the tall man in plate 14.6, the short man's bow 13.9.

**test_board_air on 96d9333e: one thing red (told twice): BA2, the heater over a cloak, the horse standing (halt), 6.9 cm of it in what is beneath.** 13 known ones open; the gallops with a cloak much better than their known numbers (39.2 to 8.9, 34.8 to 6.3, 26.1 to 6.8, 32.9 to 8.0). GT7 has the same commit for MOTION (0101_122927) with the same rc.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| table_gear_on_back [--fixed-fps 60] | 96d9333e | **FAIL** rc=1 | 207 | 3.9 | 0 |
| test_gear_on_back [--fixed-fps 60] | 96d9333e | **FAIL** rc=1 | 60 | 3.9 | 0 |
| test_board_air [--fixed-fps 60] | 96d9333e | **FAIL** rc=2 | 72 | 3.9 | 0 |

**table_gear_on_back [--fixed-fps 60]** @ 96d9333e (rc=1, 207 s)
```
  [FAIL] GB2 :: crossbow_and_kite_cloak, sit, shield_back kite_shield: its middle 14.6 cm off (tick 20), socket (0.39, 0.08, 0.07) (known: 14.6, before 12.8)
  [FAIL] NEW GB2 :: crossbow_and_kite_cloak, halt, shield_back kite_shield: its middle 14.0 cm off (tick 115), socket (0.0, 0.22, 0.04)
  [FAIL] NEW GB2 :: crossbow_and_kite_cloak, trot, shield_back kite_shield: its middle 13.5 cm off (tick 45), socket (0.0, 0.23, 0.04)
  [FAIL] NEW GB2 :: crossbow_and_kite_cloak, gallop, shield_back kite_shield: its middle 15.0 cm off (tick 95), socket (0.0, 0.22, 0.04)
  [FAIL] GB2 :: kite_cloak, sit, shield_back kite_shield: its middle 14.6 cm off (tick 20), socket (0.39, 0.08, 0.07) (known: 14.6, before 12.8)
  [FAIL] NEW GB2 :: kite_cloak, halt, shield_back kite_shield: its middle 14.0 cm off (tick 115), socket (0.0, 0.22, 0.04)
  [FAIL] NEW GB2 :: kite_cloak, trot, shield_back kite_shield: its middle 13.5 cm off (tick 45), socket (0.0, 0.23, 0.04)
  [FAIL] NEW GB2 :: kite_cloak, gallop, shield_back kite_shield: its middle 15.0 cm off (tick 95), socket (0.0, 0.22, 0.04)
  [FAIL] GB1 :: heater_cloak, walk, stow_hip arming_sword: 6.8 cm off at the nearest (tick 125) (known: 6.8, before 0.0)
  [FAIL] GB1 :: heater_cloak, back, stow_hip arming_sword: 6.4 cm off at the nearest (tick 75) (known: 6.4, before 0.0)
  [FAIL] GB2 :: heater_cloak, sit, shield_back heater_shield: its middle 12.4 cm off (tick 20), socket (0.35, -0.06, 0.01) (known: 12.5, before 0.0)
  [FAIL] NEW GB2 :: kite_tall_plate, halt, shield_back kite_shield: its middle 14.6 cm off (tick 30), socket (0.0, 0.24, 0.04)
  [FAIL] NEW GB2 :: kite_tall_plate, trot, shield_back kite_shield: its middle 14.6 cm off (tick 15), socket (0.0, 0.22, 0.04)
  [FAIL] NEW GB2 :: kite_tall_plate, gallop, shield_back kite_shield: its middle 14.4 cm off (tick 65), socket (0.0, 0.22, 0.04)
  [FAIL] GB2 :: heater_short, sit, shield_back heater_shield: its middle 14.8 cm off (tick 30), socket (0.4, -0.02, -0.01) (known: 14.8, before 14.8)
  [FAIL] NEW GB2 :: heater_short, halt, shield_back heater_shield: its middle 16.3 cm off (tick 15), socket (0.0, 0.25, 0.04)
  [FAIL] NEW GB2 :: heater_short, trot, shield_back heater_shield: its middle 12.5 cm off (tick 30), socket (0.0, 0.19, 0.04)
  [FAIL] GB2 :: heater_short, gallop, shield_back heater_shield: its middle 12.5 cm off (tick 235), socket (0.0, 0.0, 0.03) (known: 12.5, before 12.5)
  [FAIL] GB2 :: spear_heater, sit, shield_back heater_shield: its middle 12.6 cm off (tick 5), socket (0.0, 0.08, 0.01) (known: 12.6, before 0.0)
  [FAIL] GB2 :: spear_heater, swim, shield_back heater_shield: its middle 17.3 cm off (tick 35), socket (0.0, 0.0, -0.03) (known: 17.3, before 14.4)
  [FAIL] NEW GB2 :: spear_heater, halt, shield_back heater_shield: its middle 16.2 cm off (tick 20), socket (0.0, 0.26, 0.04)
  [FAIL] NEW GB2 :: spear_heater, trot, shield_back heater_shield: its middle 14.0 cm off (tick 35), socket (0.0, 0.19, 0.04)
  [FAIL] NEW GB2 :: spear_heater, gallop, shield_back heater_shield: its middle 16.6 cm off (tick 40), socket (0.0, 0.14, 0.01)
  [FAIL] NEW GB2 :: bow_short, halt, stow_back recurve_bow: its middle 13.9 cm off (tick 15), socket (0.0, 0.25, 0.04)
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
  [FAIL] NEW GB2 :: bow_and_kite, halt, shield_back kite_shield: its middle 26.8 cm off (tick 20), socket (0.13, 0.16, 0.04)
  [FAIL] NEW GB4 :: bow_and_kite, halt, shield_back kite_shield: its middle 31.3 cm from his back
  [FAIL] NEW GB2 :: bow_and_kite, trot, shield_back kite_shield: its middle 23.6 cm off (tick 50), socket (0.0, 0.25, 0.02)
  [FAIL] NEW GB4 :: bow_and_kite, trot, shield_back kite_shield: its middle 26.9 cm from his back
  [FAIL] NEW GB2 :: bow_and_kite, gallop, shield_back kite_shield: its middle 14.9 cm off (tick 60), socket (0.0, 0.22, 0.0)
```

table_gear_on_back [--fixed-fps 60] @ 96d9333e, lines asked for:
```
  [FAIL] NEW GB2 :: crossbow_and_kite_cloak, halt, shield_back kite_shield: its middle 14.0 cm off (tick 115), socket (0.0, 0.22, 0.04)
  [FAIL] NEW GB2 :: crossbow_and_kite_cloak, trot, shield_back kite_shield: its middle 13.5 cm off (tick 45), socket (0.0, 0.23, 0.04)
  [FAIL] NEW GB2 :: crossbow_and_kite_cloak, gallop, shield_back kite_shield: its middle 15.0 cm off (tick 95), socket (0.0, 0.22, 0.04)
  [FAIL] NEW GB2 :: kite_cloak, halt, shield_back kite_shield: its middle 14.0 cm off (tick 115), socket (0.0, 0.22, 0.04)
  [FAIL] NEW GB2 :: kite_cloak, trot, shield_back kite_shield: its middle 13.5 cm off (tick 45), socket (0.0, 0.23, 0.04)
  [FAIL] NEW GB2 :: kite_cloak, gallop, shield_back kite_shield: its middle 15.0 cm off (tick 95), socket (0.0, 0.22, 0.04)
  [FAIL] NEW GB2 :: kite_tall_plate, halt, shield_back kite_shield: its middle 14.6 cm off (tick 30), socket (0.0, 0.24, 0.04)
  [FAIL] NEW GB2 :: kite_tall_plate, trot, shield_back kite_shield: its middle 14.6 cm off (tick 15), socket (0.0, 0.22, 0.04)
  [FAIL] NEW GB2 :: kite_tall_plate, gallop, shield_back kite_shield: its middle 14.4 cm off (tick 65), socket (0.0, 0.22, 0.04)
  [FAIL] NEW GB2 :: heater_short, halt, shield_back heater_shield: its middle 16.3 cm off (tick 15), socket (0.0, 0.25, 0.04)
  [FAIL] NEW GB2 :: heater_short, trot, shield_back heater_shield: its middle 12.5 cm off (tick 30), socket (0.0, 0.19, 0.04)
  [FAIL] NEW GB2 :: spear_heater, halt, shield_back heater_shield: its middle 16.2 cm off (tick 20), socket (0.0, 0.26, 0.04)
  [FAIL] NEW GB2 :: spear_heater, trot, shield_back heater_shield: its middle 14.0 cm off (tick 35), socket (0.0, 0.19, 0.04)
  [FAIL] NEW GB2 :: spear_heater, gallop, shield_back heater_shield: its middle 16.6 cm off (tick 40), socket (0.0, 0.14, 0.01)
  [FAIL] NEW GB2 :: bow_short, halt, stow_back recurve_bow: its middle 13.9 cm off (tick 15), socket (0.0, 0.25, 0.04)
  [FAIL] NEW GB2 :: bow_and_kite, halt, shield_back kite_shield: its middle 26.8 cm off (tick 20), socket (0.13, 0.16, 0.04)
  [FAIL] NEW GB4 :: bow_and_kite, halt, shield_back kite_shield: its middle 31.3 cm from his back
  [FAIL] NEW GB2 :: bow_and_kite, trot, shield_back kite_shield: its middle 23.6 cm off (tick 50), socket (0.0, 0.25, 0.02)
  [FAIL] NEW GB4 :: bow_and_kite, trot, shield_back kite_shield: its middle 26.9 cm from his back
  [FAIL] NEW GB2 :: bow_and_kite, gallop, shield_back kite_shield: its middle 14.9 cm off (tick 60), socket (0.0, 0.22, 0.0)
GEAR ON BACK: 1295 checks, 41 failed
```

**test_gear_on_back [--fixed-fps 60]** @ 96d9333e (rc=1, 60 s)
```
  [FAIL] GB2 :: kite_tall_plate, gallop, shield_back kite_shield: its middle 14.6 cm off (tick 5), socket (0.0, 0.26, 0.04)
  [FAIL] GB2 :: bow_short, gallop, stow_back recurve_bow: its middle 13.9 cm off (tick 15), socket (0.0, 0.25, 0.04)
GEAR ON BACK: 132 checks, 2 failed
```

**test_board_air [--fixed-fps 60]** @ 96d9333e (rc=2, 72 s)
```
  [FAIL] BA2 :: heater_shield +cloak, halt: 6.9 cm of it in what is beneath
  [FAIL] BA2 :: heater_shield +cloak, halt: 6.9 cm of it in what is beneath
BOARD AIR: 91 checks, 2 failed, 13 open and known
```
