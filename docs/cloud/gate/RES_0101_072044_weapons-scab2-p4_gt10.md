# Result 0101_072044_weapons-scab2-p4_gt10 (FINAL, complete, by GT10)
- branch: claude/prod-weapons-p4 @ 277c4c8e; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **2 suites green, 5 red at the first run, 0 runs to come** (repeats and base runs are not counted); SCRIPT ERROR lines: 0; leak or orphan lines: 1

1 name(s) not on the commit asked, not run.

**Taken by GT10, 07:38 UTC: test_board_air, test_gear_on_back, test_arms_worn, test_ride_pose, test_at_ease, test_list_guard.** What is not named here is free.
**Taken by GT10, 07:39 UTC: probe_scabbard, table_gear_on_back.** What is not named here is free.
probe_scabbard and table_gear_on_back are measurements: their rc is no verdict.
Against d3ada1515a (0101_061743_weapons-table4-p4_gt10), crossbow_and_heater, the sword at his hip at a gallop: 15.4 cm under his skin now, 34.9 cm then; running 20.2 cm now, 22.2 cm then. test_board_air BA2 and test_gear_on_back GB6 are red twice, the same rows.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_board_air [--fixed-fps 60] | 277c4c8e | **FAIL** rc=6 | 76 | 3.6 | 0 |
| test_gear_on_back [--fixed-fps 60] | 277c4c8e | **FAIL** rc=1 | 60 | 3.6 | 0 |
| test_arms_worn [--fixed-fps 60] | 277c4c8e | pass | 40 | 3.3 | 0 |
| test_ride_pose | 277c4c8e | pass | 44 | 3.5 | 0 |
| test_at_ease [--fixed-fps 60] | 277c4c8e | **FAIL** rc=1 | 210 | 3.6 | 0 |
| test_list_guard | 277c4c8e | **NOT RUN** | 0 |  | 0 |
| probe_scabbard [--fixed-fps 60] | 277c4c8e | **FAIL** rc=1 | 70 | 3.6 | 0 |
| table_gear_on_back [--fixed-fps 60] | 277c4c8e | **FAIL** rc=1 | 190 | 3.6 | 0 |
| test_board_air (once more) [--fixed-fps 60] | 277c4c8e | **FAIL** rc=6 | 74 | 3.6 | 0 |
| test_gear_on_back (once more) [--fixed-fps 60] | 277c4c8e | **FAIL** rc=1 | 58 | 3.6 | 0 |
| test_at_ease (once more) [--fixed-fps 60] | 277c4c8e | **FAIL** rc=1 | 217 | 3.6 | 0 |

**test_board_air [--fixed-fps 60]** @ 277c4c8e (rc=6, 76 s)
```
  [FAIL] BA2 :: kite_shield +cloak, gallop: 44.3 cm of it in what is beneath
  [FAIL] BA2 :: kite_shield +bow +cloak, gallop: 40.6 cm of it in what is beneath
  [FAIL] BA2 :: heater_shield +cloak, gallop: 32.4 cm of it in what is beneath
  [FAIL] BA2 :: heater_shield +bow +cloak, gallop: 37.5 cm of it in what is beneath
  [FAIL] BA2 :: heater_shield +cloak, gallop: 32.4 cm of it in what is beneath
  [FAIL] BA2 :: heater_shield +bow +cloak, gallop: 37.5 cm of it in what is beneath
BOARD AIR: 96 checks, 6 failed, 8 open and known
```

**test_gear_on_back [--fixed-fps 60]** @ 277c4c8e (rc=1, 60 s)
```
  [FAIL] GB6 :: crossbow_and_heater, stand, stow_hip arming_sword: 14.5 cm under his skin (tick 145)
  [FAIL] GB6 :: crossbow_and_heater, run, stow_hip arming_sword: 20.2 cm under his skin (tick 55)
  [FAIL] GB6 :: crossbow_and_heater, swim, shield_back heater_shield: 4.2 cm under his skin (tick 145)
  [FAIL] GB6 :: crossbow_and_heater, gallop, stow_hip arming_sword: 15.4 cm under his skin (tick 260)
  [FAIL] GB6 :: crossbow_and_heater, gallop, shield_back heater_shield: 4.2 cm under his skin (tick 0)
  [FAIL] GB6 :: heater, stand, stow_hip arming_sword: 14.5 cm under his skin (tick 145)
  [FAIL] GB6 :: heater, run, stow_hip arming_sword: 20.2 cm under his skin (tick 55)
  [FAIL] GB6 :: heater, swim, shield_back heater_shield: 4.2 cm under his skin (tick 145)
  [FAIL] GB6 :: heater, gallop, stow_hip arming_sword: 15.4 cm under his skin (tick 260)
  [FAIL] GB6 :: heater, gallop, shield_back heater_shield: 4.2 cm under his skin (tick 0)
  [FAIL] GB6 :: kite_tall_plate, stand, stow_hip arming_sword: 18.9 cm under his skin (tick 145)
  [FAIL] GB6 :: kite_tall_plate, run, stow_hip arming_sword: 19.6 cm under his skin (tick 130)
  [FAIL] GB6 :: kite_tall_plate, sit, stow_hip arming_sword: 18.8 cm under his skin (tick 5)
  [FAIL] GB6 :: kite_tall_plate, gallop, stow_hip arming_sword: 15.6 cm under his skin (tick 260)
  [FAIL] GB6 :: longsword_plate_cloak, run, stow_back bastard_longsword: 23.3 cm under his skin (tick 15)
  [FAIL] GB6 :: longsword_plate_cloak, sit, stow_back bastard_longsword: 18.1 cm under his skin (tick 0)
  [FAIL] GB6 :: longsword_plate_cloak, swim, stow_back bastard_longsword: 10.2 cm under his skin (tick 145)
  [FAIL] GB6 :: longsword_plate_cloak, gallop, stow_back bastard_longsword: 34.5 cm under his skin (tick 150)
  [FAIL] GB6 :: bow_short, run, stow_back recurve_bow: 10.9 cm under his skin (tick 40)
GEAR ON BACK: 148 checks, 19 failed
```

**test_at_ease [--fixed-fps 60]** @ 277c4c8e (rc=1, 210 s)
```
  [FAIL] small: sit stow_hip is off the ground -- -2.1 cm
  [FAIL] tall: ride arms_hip touches him -- off him 5.8 cm (arming_sword heater_shield), into him 0.0 cm (war_hammer ; torso, -25 cm under the seat's middle)
  [FAIL] robe: run stow_hip touches him -- off him 3.2 cm (war_hammer ), into him 6.0 cm (battle_axe kite_shield; skirt, 36 cm under the seat's middle)
  [FAIL] robe: sprint stow_hip touches him -- off him 3.2 cm (war_hammer ), into him 5.9 cm (battle_axe kite_shield; skirt, 36 cm under the seat's middle)
  [FAIL] robe: sit stow_hip is off the ground -- -2.1 cm
```

**test_list_guard** @ 277c4c8e (rc=-2, 0 s)
```
no such suite on this commit
```

**probe_scabbard [--fixed-fps 60]** @ 277c4c8e (rc=1, 70 s)
```
  [FAIL] SCAB 0 deg, kite_shield, stand :: in his body: scabbard 0 cm, sword 0 cm
  [FAIL] SCAB 0 deg, kite_shield, stand :: in the board 1.8 cm
  [FAIL] SCAB 0 deg, kite_shield, walk :: in his body: scabbard 0 cm, sword 0 cm
  [FAIL] SCAB 0 deg, kite_shield, walk :: in the board 5.5 cm
  [FAIL] SCAB 0 deg, kite_shield, run :: in his body: scabbard 0 cm, sword 0 cm
  [FAIL] SCAB 0 deg, kite_shield, run :: in the board 2.2 cm
  [FAIL] SCAB 0 deg, kite_shield, sit :: in his body: scabbard 0 cm, sword 0 cm
  [FAIL] SCAB 0 deg, kite_shield, sit :: in the board 1.7 cm
  [FAIL] SCAB 0 deg, kite_shield, halt :: in his body: scabbard 0 cm, sword 0 cm
  [FAIL] SCAB 0 deg, kite_shield, halt :: in the board 2.3 cm
  [FAIL] SCAB 0 deg, kite_shield, gallop :: in his body: scabbard 0 cm, sword 0 cm
  [FAIL] SCAB 0 deg, kite_shield, gallop :: in the board 2.2 cm
  [FAIL] SCAB 0 deg, kite_shield, swim :: in his body: scabbard 0 cm, sword 0 cm
  [FAIL] SCAB 0 deg, kite_shield, swim :: in the board 0.0 cm
  [FAIL] SCAB 0 deg, kite_shield +cloak, stand :: in his body: scabbard 0 cm, sword 0 cm
  [FAIL] SCAB 0 deg, kite_shield +cloak, stand :: in the board 2.2 cm
  [FAIL] SCAB 0 deg, kite_shield +cloak, walk :: in his body: scabbard 4 cm, sword 4 cm
  [FAIL] SCAB 0 deg, kite_shield +cloak, walk :: in the board 2.3 cm
  [FAIL] SCAB 0 deg, kite_shield +cloak, run :: in his body: scabbard 0 cm, sword 0 cm
  [FAIL] SCAB 0 deg, kite_shield +cloak, run :: in the board 0.6 cm
  [FAIL] SCAB 0 deg, kite_shield +cloak, sit :: in his body: scabbard 0 cm, sword 0 cm
  [FAIL] SCAB 0 deg, kite_shield +cloak, sit :: in the board 2.1 cm
  [FAIL] SCAB 0 deg, kite_shield +cloak, halt :: in his body: scabbard 0 cm, sword 0 cm
  [FAIL] SCAB 0 deg, kite_shield +cloak, halt :: in the board 0.0 cm
  [FAIL] SCAB 0 deg, kite_shield +cloak, gallop :: in his body: scabbard 0 cm, sword 0 cm
  [FAIL] SCAB 0 deg, kite_shield +cloak, gallop :: in the board 0.0 cm
  [FAIL] SCAB 0 deg, kite_shield +cloak, swim :: in his body: scabbard 0 cm, sword 0 cm
  [FAIL] SCAB 0 deg, kite_shield +cloak, swim :: in the board 0.0 cm
  [FAIL] SCAB 0 deg, heater_shield, stand :: in his body: scabbard 0 cm, sword 0 cm
  [FAIL] SCAB 0 deg, heater_shield, stand :: in the board 2.4 cm
  [FAIL] SCAB 0 deg, heater_shield, walk :: in his body: scabbard 0 cm, sword 0 cm
  [FAIL] SCAB 0 deg, heater_shield, walk :: in the board 2.3 cm
  [FAIL] SCAB 0 deg, heater_shield, run :: in his body: scabbard 0 cm, sword 0 cm
  [FAIL] SCAB 0 deg, heater_shield, run :: in the board 2.3 cm
  [FAIL] SCAB 0 deg, heater_shield, sit :: in his body: scabbard 0 cm, sword 0 cm
  [FAIL] SCAB 0 deg, heater_shield, sit :: in the board 1.7 cm
  [FAIL] SCAB 0 deg, heater_shield, halt :: in his body: scabbard 0 cm, sword 0 cm
  [FAIL] SCAB 0 deg, heater_shield, halt :: in the board 0.0 cm
  [FAIL] SCAB 0 deg, heater_shield, gallop :: in his body: scabbard 0 cm, sword 0 cm
  [FAIL] SCAB 0 deg, heater_shield, gallop :: in the board 0.0 cm
```

probe_scabbard [--fixed-fps 60] @ 277c4c8e, lines asked for:
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org
  [FAIL] SCAB 0 deg, kite_shield, stand :: in his body: scabbard 0 cm, sword 0 cm
  [FAIL] SCAB 0 deg, kite_shield, stand :: in the board 1.8 cm
  [FAIL] SCAB 0 deg, kite_shield, walk :: in his body: scabbard 0 cm, sword 0 cm
  [FAIL] SCAB 0 deg, kite_shield, walk :: in the board 5.5 cm
  [FAIL] SCAB 0 deg, kite_shield, run :: in his body: scabbard 0 cm, sword 0 cm
  [FAIL] SCAB 0 deg, kite_shield, run :: in the board 2.2 cm
  [FAIL] SCAB 0 deg, kite_shield, sit :: in his body: scabbard 0 cm, sword 0 cm
  [FAIL] SCAB 0 deg, kite_shield, sit :: in the board 1.7 cm
  [FAIL] SCAB 0 deg, kite_shield, halt :: in his body: scabbard 0 cm, sword 0 cm
  [FAIL] SCAB 0 deg, kite_shield, halt :: in the board 2.3 cm
  [FAIL] SCAB 0 deg, kite_shield, gallop :: in his body: scabbard 0 cm, sword 0 cm
  [FAIL] SCAB 0 deg, kite_shield, gallop :: in the board 2.2 cm
  [FAIL] SCAB 0 deg, kite_shield, swim :: in his body: scabbard 0 cm, sword 0 cm
  [FAIL] SCAB 0 deg, kite_shield, swim :: in the board 0.0 cm
  [FAIL] SCAB 0 deg, kite_shield +cloak, stand :: in his body: scabbard 0 cm, sword 0 cm
  [FAIL] SCAB 0 deg, kite_shield +cloak, stand :: in the board 2.2 cm
  [FAIL] SCAB 0 deg, kite_shield +cloak, walk :: in his body: scabbard 4 cm, sword 4 cm
  [FAIL] SCAB 0 deg, kite_shield +cloak, walk :: in the board 2.3 cm
  [FAIL] SCAB 0 deg, kite_shield +cloak, run :: in his body: scabbard 0 cm, sword 0 cm
  [FAIL] SCAB 0 deg, kite_shield +cloak, run :: in the board 0.6 cm
  [FAIL] SCAB 0 deg, kite_shield +cloak, sit :: in his body: scabbard 0 cm, sword 0 cm
  [FAIL] SCAB 0 deg, kite_shield +cloak, sit :: in the board 2.1 cm
  [FAIL] SCAB 0 deg, kite_shield +cloak, halt :: in his body: scabbard 0 cm, sword 0 cm
  [FAIL] SCAB 0 deg, kite_shield +cloak, halt :: in the board 0.0 cm
  [FAIL] SCAB 0 deg, kite_shield +cloak, gallop :: in his body: scabbard 0 cm, sword 0 cm
  [FAIL] SCAB 0 deg, kite_shield +cloak, gallop :: in the board 0.0 cm
  [FAIL] SCAB 0 deg, kite_shield +cloak, swim :: in his body: scabbard 0 cm, sword 0 cm
  [FAIL] SCAB 0 deg, kite_shield +cloak, swim :: in the board 0.0 cm
  [FAIL] SCAB 0 deg, heater_shield, stand :: in his body: scabbard 0 cm, sword 0 cm
  [FAIL] SCAB 0 deg, heater_shield, stand :: in the board 2.4 cm
  [FAIL] SCAB 0 deg, heater_shield, walk :: in his body: scabbard 0 cm, sword 0 cm
  [FAIL] SCAB 0 deg, heater_shield, walk :: in the board 2.3 cm
  [FAIL] SCAB 0 deg, heater_shield, run :: in his body: scabbard 0 cm, sword 0 cm
  [FAIL] SCAB 0 deg, heater_shield, run :: in the board 2.3 cm
  [FAIL] SCAB 0 deg, heater_shield, sit :: in his body: scabbard 0 cm, sword 0 cm
  [FAIL] SCAB 0 deg, heater_shield, sit :: in the board 1.7 cm
  [FAIL] SCAB 0 deg, heater_shield, halt :: in his body: scabbard 0 cm, sword 0 cm
  [FAIL] SCAB 0 deg, heater_shield, halt :: in the board 0.0 cm
  [FAIL] SCAB 0 deg, heater_shield, gallop :: in his body: scabbard 0 cm, sword 0 cm
  [FAIL] SCAB 0 deg, heater_shield, gallop :: in the board 0.0 cm
  [FAIL] SCAB 0 deg, heater_shield, swim :: in his body: scabbard 0 cm, sword 0 cm
  [FAIL] SCAB 0 deg, heater_shield, swim :: in the board 0.0 cm
  [FAIL] SCAB 0 deg, heater_shield +cloak, stand :: in his body: scabbard 0 cm, sword 0 cm
  [FAIL] SCAB 0 deg, heater_shield +cloak, stand :: in the board 0.0 cm
  [FAIL] SCAB 0 deg, heater_shield +cloak, walk :: in his body: scabbard 4 cm, sword 4 cm
  [FAIL] SCAB 0 deg, heater_shield +cloak, walk :: in the board 0.0 cm
  [FAIL] SCAB 0 deg, heater_shield +cloak, run :: in his body: scabbard 0 cm, sword 0 cm
  [FAIL] SCAB 0 deg, heater_shield +cloak, run :: in the board 0.0 cm
  [FAIL] SCAB 0 deg, heater_shield +cloak, sit :: in his body: scabbard 0 cm, sword 0 cm
  [FAIL] SCAB 0 deg, heater_shield +cloak, sit :: in the board 2.1 cm
  [FAIL] SCAB 0 deg, heater_shield +cloak, halt :: in his body: scabbard 0 cm, sword 0 cm
  [FAIL] SCAB 0 deg, heater_shield +cloak, halt :: in the board 0.0 cm
  [FAIL] SCAB 0 deg, heater_shield +cloak, gallop :: in his body: scabbard 0 cm, sword 0 cm
  [FAIL] SCAB 0 deg, heater_shield +cloak, gallop :: in the board 0.0 cm
GEAR ON BACK: 0 checks, 0 failed
  [FAIL] SCAB 0 deg, heater_shield +cloak, swim :: in the board 0.0 cm
  [FAIL] SCAB 30 deg, heater_shield +cloak, swim :: in his body: scabbard 0 cm, sword 0 cm
  [FAIL] SCAB 30 deg, kite_shield, stand :: in his body: scabbard 0 cm, sword 0 cm
  [FAIL] SCAB 30 deg, kite_shield, stand :: in the board 0.0 cm
  [FAIL] SCAB 30 deg, kite_shield, walk :: in his body: scabbard 0 cm, sword 0 cm
  [FAIL] SCAB 30 deg, kite_shield, walk :: in the board 0.0 cm
  [FAIL] SCAB 30 deg, kite_shield, run :: in his body: scabbard 0 cm, sword 0 cm
  [FAIL] SCAB 30 deg, kite_shield, run :: in the board 0.0 cm
  [FAIL] SCAB 30 deg, kite_shield, sit :: in his body: scabbard 0 cm, sword 0 cm
  [FAIL] SCAB 30 deg, kite_shield, sit :: in the board 1.7 cm
  [FAIL] SCAB 30 deg, kite_shield, halt :: in his body: scabbard 0 cm, sword 0 cm
  [FAIL] SCAB 30 deg, kite_shield, halt :: in the board 0.0 cm
  [FAIL] SCAB 30 deg, kite_shield, gallop :: in his body: scabbard 2 cm, sword 2 cm
  [FAIL] SCAB 30 deg, kite_shield, gallop :: in the board 0.0 cm
  [FAIL] SCAB 30 deg, kite_shield, swim :: in his body: scabbard 0 cm, sword 0 cm
  [FAIL] SCAB 30 deg, kite_shield, swim :: in the board 0.0 cm
  [FAIL] SCAB 30 deg, kite_shield +cloak, stand :: in his body: scabbard 0 cm, sword 0 cm
  [FAIL] SCAB 30 deg, kite_shield +cloak, stand :: in the board 0.0 cm
  [FAIL] SCAB 30 deg, kite_shield +cloak, walk :: in his body: scabbard 0 cm, sword 2 cm
  [FAIL] SCAB 30 deg, kite_shield +cloak, walk :: in the board 0.0 cm
  [FAIL] SCAB 30 deg, kite_shield +cloak, run :: in his body: scabbard 0 cm, sword 2 cm
  [FAIL] SCAB 30 deg, kite_shield +cloak, run :: in the board 0.0 cm
  [FAIL] SCAB 30 deg, kite_shield +cloak, sit :: in his body: scabbard 0 cm, sword 0 cm
  [FAIL] SCAB 30 deg, kite_shield +cloak, sit :: in the board 1.6 cm
  [FAIL] SCAB 30 deg, kite_shield +cloak, halt :: in his body: scabbard 0 cm, sword 0 cm
  [FAIL] SCAB 30 deg, kite_shield +cloak, halt :: in the board 0.0 cm
  [FAIL] SCAB 30 deg, kite_shield +cloak, gallop :: in his body: scabbard 0 cm, sword 0 cm
  [FAIL] SCAB 30 deg, kite_shield +cloak, gallop :: in the board 0.0 cm
  [FAIL] SCAB 30 deg, kite_shield +cloak, swim :: in his body: scabbard 0 cm, sword 0 cm
  [FAIL] SCAB 30 deg, kite_shield +cloak, swim :: in the board 0.0 cm
  [FAIL] SCAB 30 deg, heater_shield, stand :: in his body: scabbard 0 cm, sword 0 cm
  [FAIL] SCAB 30 deg, heater_shield, stand :: in the board 0.0 cm
  [FAIL] SCAB 30 deg, heater_shield, walk :: in his body: scabbard 0 cm, sword 0 cm
  [FAIL] SCAB 30 deg, heater_shield, walk :: in the board 0.0 cm
  [FAIL] SCAB 30 deg, heater_shield, run :: in his body: scabbard 0 cm, sword 0 cm
  [FAIL] SCAB 30 deg, heater_shield, run :: in the board 0.0 cm
  [FAIL] SCAB 30 deg, heater_shield, sit :: in his body: scabbard 0 cm, sword 0 cm
  [FAIL] SCAB 30 deg, heater_shield, sit :: in the board 1.7 cm
  [FAIL] SCAB 30 deg, heater_shield, halt :: in his body: scabbard 0 cm, sword 0 cm
  [FAIL] SCAB 30 deg, heater_shield, halt :: in the board 0.0 cm
  [FAIL] SCAB 30 deg, heater_shield, gallop :: in his body: scabbard 2 cm, sword 2 cm
  [FAIL] SCAB 30 deg, heater_shield, gallop :: in the board 0.0 cm
  [FAIL] SCAB 30 deg, heater_shield, swim :: in his body: scabbard 0 cm, sword 0 cm
  [FAIL] SCAB 30 deg, heater_shield, swim :: in the board 0.0 cm
  [FAIL] SCAB 30 deg, heater_shield +cloak, stand :: in his body: scabbard 0 cm, sword 0 cm
  [FAIL] SCAB 30 deg, heater_shield +cloak, stand :: in the board 0.0 cm
  [FAIL] SCAB 30 deg, heater_shield +cloak, walk :: in his body: scabbard 0 cm, sword 2 cm
  [FAIL] SCAB 30 deg, heater_shield +cloak, walk :: in the board 0.0 cm
  [FAIL] SCAB 30 deg, heater_shield +cloak, run :: in his body: scabbard 0 cm, sword 2 cm
  [FAIL] SCAB 30 deg, heater_shield +cloak, run :: in the board 0.0 cm
  [FAIL] SCAB 30 deg, heater_shield +cloak, sit :: in his body: scabbard 0 cm, sword 0 cm
  [FAIL] SCAB 30 deg, heater_shield +cloak, sit :: in the board 2.1 cm
  [FAIL] SCAB 30 deg, heater_shield +cloak, halt :: in his body: scabbard 0 cm, sword 0 cm
  [FAIL] SCAB 30 deg, heater_shield +cloak, halt :: in the board 0.0 cm
  [FAIL] SCAB 30 deg, heater_shield +cloak, gallop :: in his body: scabbard 0 cm, sword 0 cm
  [FAIL] SCAB 30 deg, heater_shield +cloak, gallop :: in the board 0.0 cm
GEAR ON BACK: 0 checks, 0 failed
  [FAIL] SCAB 30 deg, heater_shield +cloak, swim :: in the board 0.0 cm
```

**table_gear_on_back [--fixed-fps 60]** @ 277c4c8e (rc=1, 190 s)
```
  [FAIL] NEW GB6 :: crossbow_and_heater, stand, stow_hip arming_sword: 14.5 cm under his skin (tick 145)
  [FAIL] NEW GB6 :: crossbow_and_heater, walk, stow_hip arming_sword: 21.0 cm under his skin (tick 40)
  [FAIL] NEW GB6 :: crossbow_and_heater, walk, shield_back heater_shield: 5.5 cm under his skin (tick 85)
  [FAIL] NEW GB6 :: crossbow_and_heater, run, stow_hip arming_sword: 20.0 cm under his skin (tick 115)
  [FAIL] NEW GB6 :: crossbow_and_heater, sprint, stow_hip arming_sword: 19.4 cm under his skin (tick 115)
  [FAIL] NEW GB6 :: crossbow_and_heater, back, stow_hip arming_sword: 18.4 cm under his skin (tick 55)
  [FAIL] NEW GB6 :: crossbow_and_heater, back, shield_back heater_shield: 11.4 cm under his skin (tick 0)
  [FAIL] NEW GB6 :: crossbow_and_heater, sit, shield_back heater_shield: 4.3 cm under his skin (tick 25)
  [FAIL] NEW GB6 :: crossbow_and_heater, swim, shield_back heater_shield: 4.2 cm under his skin (tick 145)
  [FAIL] NEW GB6 :: crossbow_and_heater, halt, shield_back heater_shield: 4.2 cm under his skin (tick 0)
  [FAIL] NEW GB6 :: crossbow_and_heater, gallop, stow_hip arming_sword: 15.2 cm under his skin (tick 170)
  [FAIL] NEW GB6 :: crossbow, back, stow_back recurve_bow: 11.9 cm under his skin (tick 0)
  [FAIL] NEW GB6 :: crossbow_and_kite_cloak, stand, stow_hip arming_sword: 29.5 cm under his skin (tick 140)
  [FAIL] NEW GB6 :: crossbow_and_kite_cloak, stand, shield_back kite_shield: 4.6 cm under his skin (tick 10)
  [FAIL] NEW GB6 :: crossbow_and_kite_cloak, walk, stow_hip arming_sword: 32.5 cm under his skin (tick 0)
  [FAIL] NEW GB6 :: crossbow_and_kite_cloak, walk, shield_back kite_shield: 14.3 cm under his skin (tick 10)
  [FAIL] NEW GB6 :: crossbow_and_kite_cloak, run, stow_hip arming_sword: 23.4 cm under his skin (tick 120)
  [FAIL] NEW GB6 :: crossbow_and_kite_cloak, run, shield_back kite_shield: 27.1 cm under his skin (tick 15)
  [FAIL] NEW GB6 :: crossbow_and_kite_cloak, sprint, stow_hip arming_sword: 20.9 cm under his skin (tick 45)
  [FAIL] NEW GB6 :: crossbow_and_kite_cloak, sprint, shield_back kite_shield: 35.8 cm under his skin (tick 10)
  [FAIL] NEW GB6 :: crossbow_and_kite_cloak, sprint, arms_back recurve_bow: 4.4 cm under his skin (tick 15)
  [FAIL] NEW GB6 :: crossbow_and_kite_cloak, back, stow_hip arming_sword: 21.1 cm under his skin (tick 90)
  [FAIL] NEW GB6 :: crossbow_and_kite_cloak, back, shield_back kite_shield: 52.1 cm under his skin (tick 0)
  [FAIL] NEW GB6 :: crossbow_and_kite_cloak, back, arms_back recurve_bow: 20.2 cm under his skin (tick 0)
  [FAIL] NEW GB6 :: crossbow_and_kite_cloak, crouch, shield_back kite_shield: 4.2 cm under his skin (tick 20)
  [FAIL] NEW GB6 :: crossbow_and_kite_cloak, sneak, stow_hip arming_sword: 18.8 cm under his skin (tick 50)
  [FAIL] NEW GB6 :: crossbow_and_kite_cloak, sneak, shield_back kite_shield: 8.0 cm under his skin (tick 75)
  [FAIL] NEW GB6 :: crossbow_and_kite_cloak, sit, stow_hip arming_sword: 19.7 cm under his skin (tick 5)
  [FAIL] NEW GB6 :: crossbow_and_kite_cloak, sit, shield_back kite_shield: 11.8 cm under his skin (tick 5)
  [FAIL] GB2 :: crossbow_and_kite_cloak, sit, shield_back kite_shield: its middle 12.8 cm off (tick 20), socket (0.39, 0.08, 0.04) (known: 12.8, before 46.0)
  [FAIL] NEW GB6 :: crossbow_and_kite_cloak, fall, shield_back kite_shield: 7.4 cm under his skin (tick 20)
  [FAIL] NEW GB6 :: crossbow_and_kite_cloak, swim, shield_back kite_shield: 8.8 cm under his skin (tick 60)
  [FAIL] NEW GB6 :: crossbow_and_kite_cloak, halt, shield_back kite_shield: 26.6 cm under his skin (tick 10)
  [FAIL] GB1 :: crossbow_and_kite_cloak, trot, stow_hip arming_sword: 6.8 cm off at the nearest (tick 50) (known: 8.7, before 8.7)
  [FAIL] NEW GB6 :: crossbow_and_kite_cloak, trot, shield_back kite_shield: 34.9 cm under his skin (tick 115)
  [FAIL] NEW GB6 :: crossbow_and_kite_cloak, gallop, shield_back kite_shield: 33.6 cm under his skin (tick 0)
  [FAIL] NEW GB6 :: hatchet, stand, stow_hip battle_axe: 12.4 cm under his skin (tick 0)
  [FAIL] NEW GB6 :: hatchet, walk, stow_hip battle_axe: 11.4 cm under his skin (tick 125)
  [FAIL] NEW GB6 :: hatchet, run, stow_hip battle_axe: 14.0 cm under his skin (tick 110)
  [FAIL] NEW GB6 :: hatchet, sprint, stow_hip battle_axe: 13.9 cm under his skin (tick 20)
```

table_gear_on_back [--fixed-fps 60] @ 277c4c8e, lines asked for:
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org
  [FAIL] NEW GB6 :: crossbow_and_heater, stand, stow_hip arming_sword: 14.5 cm under his skin (tick 145)
  [FAIL] NEW GB6 :: crossbow_and_heater, walk, stow_hip arming_sword: 21.0 cm under his skin (tick 40)
  [FAIL] NEW GB6 :: crossbow_and_heater, walk, shield_back heater_shield: 5.5 cm under his skin (tick 85)
  [FAIL] NEW GB6 :: crossbow_and_heater, run, stow_hip arming_sword: 20.0 cm under his skin (tick 115)
  [FAIL] NEW GB6 :: crossbow_and_heater, sprint, stow_hip arming_sword: 19.4 cm under his skin (tick 115)
  [FAIL] NEW GB6 :: crossbow_and_heater, back, stow_hip arming_sword: 18.4 cm under his skin (tick 55)
  [FAIL] NEW GB6 :: crossbow_and_heater, back, shield_back heater_shield: 11.4 cm under his skin (tick 0)
  [FAIL] NEW GB6 :: crossbow_and_heater, sit, shield_back heater_shield: 4.3 cm under his skin (tick 25)
  [FAIL] NEW GB6 :: crossbow_and_heater, swim, shield_back heater_shield: 4.2 cm under his skin (tick 145)
  [FAIL] NEW GB6 :: crossbow_and_heater, halt, shield_back heater_shield: 4.2 cm under his skin (tick 0)
  [FAIL] NEW GB6 :: crossbow_and_heater, gallop, stow_hip arming_sword: 15.2 cm under his skin (tick 170)
  [FAIL] NEW GB6 :: crossbow, back, stow_back recurve_bow: 11.9 cm under his skin (tick 0)
  [FAIL] NEW GB6 :: crossbow_and_kite_cloak, stand, stow_hip arming_sword: 29.5 cm under his skin (tick 140)
  [FAIL] NEW GB6 :: crossbow_and_kite_cloak, stand, shield_back kite_shield: 4.6 cm under his skin (tick 10)
  [FAIL] NEW GB6 :: crossbow_and_kite_cloak, walk, stow_hip arming_sword: 32.5 cm under his skin (tick 0)
  [FAIL] NEW GB6 :: crossbow_and_kite_cloak, walk, shield_back kite_shield: 14.3 cm under his skin (tick 10)
  [FAIL] NEW GB6 :: crossbow_and_kite_cloak, run, stow_hip arming_sword: 23.4 cm under his skin (tick 120)
  [FAIL] NEW GB6 :: crossbow_and_kite_cloak, run, shield_back kite_shield: 27.1 cm under his skin (tick 15)
  [FAIL] NEW GB6 :: crossbow_and_kite_cloak, sprint, stow_hip arming_sword: 20.9 cm under his skin (tick 45)
  [FAIL] NEW GB6 :: crossbow_and_kite_cloak, sprint, shield_back kite_shield: 35.8 cm under his skin (tick 10)
  [FAIL] NEW GB6 :: crossbow_and_kite_cloak, sprint, arms_back recurve_bow: 4.4 cm under his skin (tick 15)
  [FAIL] NEW GB6 :: crossbow_and_kite_cloak, back, stow_hip arming_sword: 21.1 cm under his skin (tick 90)
  [FAIL] NEW GB6 :: crossbow_and_kite_cloak, back, shield_back kite_shield: 52.1 cm under his skin (tick 0)
  [FAIL] NEW GB6 :: crossbow_and_kite_cloak, back, arms_back recurve_bow: 20.2 cm under his skin (tick 0)
  [FAIL] NEW GB6 :: crossbow_and_kite_cloak, crouch, shield_back kite_shield: 4.2 cm under his skin (tick 20)
  [FAIL] NEW GB6 :: crossbow_and_kite_cloak, sneak, stow_hip arming_sword: 18.8 cm under his skin (tick 50)
  [FAIL] NEW GB6 :: crossbow_and_kite_cloak, sneak, shield_back kite_shield: 8.0 cm under his skin (tick 75)
  [FAIL] NEW GB6 :: crossbow_and_kite_cloak, sit, stow_hip arming_sword: 19.7 cm under his skin (tick 5)
  [FAIL] NEW GB6 :: crossbow_and_kite_cloak, sit, shield_back kite_shield: 11.8 cm under his skin (tick 5)
  [FAIL] GB2 :: crossbow_and_kite_cloak, sit, shield_back kite_shield: its middle 12.8 cm off (tick 20), socket (0.39, 0.08, 0.04) (known: 12.8, before 46.0)
  [FAIL] NEW GB6 :: crossbow_and_kite_cloak, fall, shield_back kite_shield: 7.4 cm under his skin (tick 20)
  [FAIL] NEW GB6 :: crossbow_and_kite_cloak, swim, shield_back kite_shield: 8.8 cm under his skin (tick 60)
  [FAIL] NEW GB6 :: crossbow_and_kite_cloak, halt, shield_back kite_shield: 26.6 cm under his skin (tick 10)
  [FAIL] GB1 :: crossbow_and_kite_cloak, trot, stow_hip arming_sword: 6.8 cm off at the nearest (tick 50) (known: 8.7, before 8.7)
  [FAIL] NEW GB6 :: crossbow_and_kite_cloak, trot, shield_back kite_shield: 34.9 cm under his skin (tick 115)
  [FAIL] NEW GB6 :: crossbow_and_kite_cloak, gallop, shield_back kite_shield: 33.6 cm under his skin (tick 0)
  [FAIL] NEW GB6 :: hatchet, stand, stow_hip battle_axe: 12.4 cm under his skin (tick 0)
  [FAIL] NEW GB6 :: hatchet, walk, stow_hip battle_axe: 11.4 cm under his skin (tick 125)
  [FAIL] NEW GB6 :: hatchet, run, stow_hip battle_axe: 14.0 cm under his skin (tick 110)
  [FAIL] NEW GB6 :: hatchet, sprint, stow_hip battle_axe: 13.9 cm under his skin (tick 20)
  [FAIL] NEW GB6 :: hatchet, swim, stow_hip battle_axe: 9.1 cm under his skin (tick 45)
  [FAIL] NEW GB6 :: heater, stand, stow_hip arming_sword: 14.5 cm under his skin (tick 145)
  [FAIL] NEW GB6 :: heater, walk, stow_hip arming_sword: 21.0 cm under his skin (tick 40)
  [FAIL] NEW GB6 :: heater, walk, shield_back heater_shield: 5.5 cm under his skin (tick 85)
  [FAIL] NEW GB6 :: heater, run, stow_hip arming_sword: 20.0 cm under his skin (tick 115)
  [FAIL] NEW GB6 :: heater, sprint, stow_hip arming_sword: 19.4 cm under his skin (tick 115)
  [FAIL] NEW GB6 :: heater, back, stow_hip arming_sword: 18.4 cm under his skin (tick 55)
  [FAIL] NEW GB6 :: heater, back, shield_back heater_shield: 11.4 cm under his skin (tick 0)
  [FAIL] NEW GB6 :: heater, sit, shield_back heater_shield: 4.3 cm under his skin (tick 25)
  [FAIL] NEW GB6 :: heater, swim, shield_back heater_shield: 4.2 cm under his skin (tick 145)
  [FAIL] NEW GB6 :: heater, halt, shield_back heater_shield: 4.2 cm under his skin (tick 0)
  [FAIL] NEW GB6 :: heater, gallop, stow_hip arming_sword: 15.2 cm under his skin (tick 170)
  [FAIL] NEW GB6 :: round, stand, stow_hip arming_sword: 14.5 cm under his skin (tick 145)
  [FAIL] NEW GB6 :: round, walk, stow_hip arming_sword: 21.0 cm under his skin (tick 40)
  [FAIL] NEW GB6 :: round, walk, shield_back heater_shield: 5.5 cm under his skin (tick 85)
  [FAIL] NEW GB6 :: round, run, stow_hip arming_sword: 20.0 cm under his skin (tick 115)
  [FAIL] NEW GB6 :: round, sprint, stow_hip arming_sword: 19.4 cm under his skin (tick 115)
  [FAIL] NEW GB6 :: round, back, stow_hip arming_sword: 18.4 cm under his skin (tick 55)
  [FAIL] NEW GB6 :: round, back, shield_back heater_shield: 11.4 cm under his skin (tick 0)
  [FAIL] NEW GB6 :: round, sit, shield_back heater_shield: 4.3 cm under his skin (tick 25)
  [FAIL] NEW GB6 :: round, swim, shield_back heater_shield: 4.2 cm under his skin (tick 145)
  [FAIL] NEW GB6 :: round, halt, shield_back heater_shield: 4.2 cm under his skin (tick 0)
  [FAIL] NEW GB6 :: round, gallop, stow_hip arming_sword: 15.2 cm under his skin (tick 170)
  [FAIL] NEW GB6 :: kite_cloak, stand, stow_hip arming_sword: 29.5 cm under his skin (tick 140)
  [FAIL] NEW GB6 :: kite_cloak, stand, shield_back kite_shield: 4.8 cm under his skin (tick 10)
  [FAIL] NEW GB6 :: kite_cloak, walk, stow_hip arming_sword: 32.5 cm under his skin (tick 0)
  [FAIL] NEW GB6 :: kite_cloak, walk, shield_back kite_shield: 14.4 cm under his skin (tick 10)
  [FAIL] NEW GB6 :: kite_cloak, run, stow_hip arming_sword: 23.4 cm under his skin (tick 120)
  [FAIL] NEW GB6 :: kite_cloak, run, shield_back kite_shield: 27.1 cm under his skin (tick 15)
  [FAIL] NEW GB6 :: kite_cloak, sprint, stow_hip arming_sword: 20.9 cm under his skin (tick 45)
  [FAIL] NEW GB6 :: kite_cloak, sprint, shield_back kite_shield: 35.7 cm under his skin (tick 10)
  [FAIL] NEW GB6 :: kite_cloak, back, stow_hip arming_sword: 21.1 cm under his skin (tick 90)
  [FAIL] NEW GB6 :: kite_cloak, back, shield_back kite_shield: 52.1 cm under his skin (tick 0)
  [FAIL] NEW GB6 :: kite_cloak, crouch, shield_back kite_shield: 4.1 cm under his skin (tick 20)
  [FAIL] NEW GB6 :: kite_cloak, sneak, stow_hip arming_sword: 18.8 cm under his skin (tick 50)
  [FAIL] NEW GB6 :: kite_cloak, sneak, shield_back kite_shield: 8.3 cm under his skin (tick 10)
  [FAIL] NEW GB6 :: kite_cloak, sit, stow_hip arming_sword: 19.7 cm under his skin (tick 5)
  [FAIL] NEW GB6 :: kite_cloak, sit, shield_back kite_shield: 11.9 cm under his skin (tick 5)
  [FAIL] GB2 :: kite_cloak, sit, shield_back kite_shield: its middle 12.8 cm off (tick 20), socket (0.39, 0.08, 0.04) (known: 12.8, before 12.8)
  [FAIL] NEW GB6 :: kite_cloak, fall, shield_back kite_shield: 7.5 cm under his skin (tick 20)
  [FAIL] NEW GB6 :: kite_cloak, swim, shield_back kite_shield: 8.8 cm under his skin (tick 60)
  [FAIL] NEW GB6 :: kite_cloak, halt, shield_back kite_shield: 26.6 cm under his skin (tick 10)
  [FAIL] GB1 :: kite_cloak, trot, stow_hip arming_sword: 6.8 cm off at the nearest (tick 50) (known: 8.7, before 8.7)
  [FAIL] NEW GB6 :: kite_cloak, trot, shield_back kite_shield: 34.4 cm under his skin (tick 115)
  [FAIL] NEW GB6 :: kite_cloak, gallop, shield_back kite_shield: 33.6 cm under his skin (tick 0)
  [FAIL] NEW GB6 :: heater_cloak, stand, stow_hip arming_sword: 29.5 cm under his skin (tick 140)
  [FAIL] NEW GB6 :: heater_cloak, walk, stow_hip arming_sword: 32.5 cm under his skin (tick 0)
  [FAIL] NEW GB1 :: heater_cloak, walk, stow_hip arming_sword: 6.8 cm off at the nearest (tick 125)
  [FAIL] NEW GB6 :: heater_cloak, run, stow_hip arming_sword: 24.9 cm under his skin (tick 15)
  [FAIL] NEW GB6 :: heater_cloak, run, shield_back heater_shield: 14.5 cm under his skin (tick 15)
  [FAIL] NEW GB6 :: heater_cloak, sprint, stow_hip arming_sword: 25.6 cm under his skin (tick 0)
  [FAIL] NEW GB6 :: heater_cloak, sprint, shield_back heater_shield: 23.6 cm under his skin (tick 10)
  [FAIL] NEW GB6 :: heater_cloak, back, stow_hip arming_sword: 21.1 cm under his skin (tick 90)
  [FAIL] NEW GB6 :: heater_cloak, back, shield_back heater_shield: 40.2 cm under his skin (tick 0)
  [FAIL] NEW GB6 :: heater_cloak, sneak, stow_hip arming_sword: 18.8 cm under his skin (tick 50)
  [FAIL] NEW GB6 :: heater_cloak, sit, stow_hip arming_sword: 19.7 cm under his skin (tick 5)
  [FAIL] NEW GB6 :: heater_cloak, halt, shield_back heater_shield: 13.1 cm under his skin (tick 10)
  [FAIL] GB1 :: heater_cloak, trot, stow_hip arming_sword: 6.4 cm off at the nearest (tick 50) (known: 10.3, before 10.3)
  [FAIL] NEW GB6 :: heater_cloak, trot, shield_back heater_shield: 22.7 cm under his skin (tick 115)
  [FAIL] GB1 :: heater_cloak, gallop, stow_hip arming_sword: 6.3 cm off at the nearest (tick 95) (known: 10.0, before 10.0)
  [FAIL] NEW GB6 :: heater_cloak, gallop, shield_back heater_shield: 20.8 cm under his skin (tick 0)
  [FAIL] NEW GB6 :: kite_tall_plate, stand, stow_hip arming_sword: 18.9 cm under his skin (tick 145)
  [FAIL] NEW GB6 :: kite_tall_plate, walk, stow_hip arming_sword: 21.3 cm under his skin (tick 45)
  [FAIL] NEW GB6 :: kite_tall_plate, run, stow_hip arming_sword: 19.8 cm under his skin (tick 125)
  [FAIL] NEW GB6 :: kite_tall_plate, sprint, stow_hip arming_sword: 18.0 cm under his skin (tick 35)
  [FAIL] NEW GB6 :: kite_tall_plate, back, stow_hip arming_sword: 20.3 cm under his skin (tick 55)
  [FAIL] NEW GB6 :: kite_tall_plate, back, shield_back kite_shield: 11.8 cm under his skin (tick 0)
  [FAIL] NEW GB6 :: kite_tall_plate, sneak, stow_hip arming_sword: 18.0 cm under his skin (tick 90)
  [FAIL] NEW GB6 :: kite_tall_plate, gallop, stow_hip arming_sword: 16.8 cm under his skin (tick 170)
  [FAIL] NEW GB6 :: heater_short, stand, stow_hip arming_sword: 17.9 cm under his skin (tick 145)
  [FAIL] NEW GB6 :: heater_short, walk, stow_hip arming_sword: 23.6 cm under his skin (tick 40)
  [FAIL] NEW GB6 :: heater_short, walk, shield_back heater_shield: 6.9 cm under his skin (tick 80)
  [FAIL] NEW GB6 :: heater_short, run, stow_hip arming_sword: 22.5 cm under his skin (tick 5)
  [FAIL] NEW GB6 :: heater_short, run, shield_back heater_shield: 10.1 cm under his skin (tick 135)
  [FAIL] NEW GB6 :: heater_short, sprint, stow_hip arming_sword: 20.4 cm under his skin (tick 115)
  [FAIL] NEW GB6 :: heater_short, sprint, shield_back heater_shield: 8.6 cm under his skin (tick 95)
  [FAIL] NEW GB6 :: heater_short, back, stow_hip arming_sword: 21.2 cm under his skin (tick 85)
  [FAIL] NEW GB6 :: heater_short, crouch, stow_hip arming_sword: 25.1 cm under his skin (tick 0)
  [FAIL] NEW GB6 :: heater_short, sneak, stow_hip arming_sword: 16.0 cm under his skin (tick 35)
  [FAIL] GB2 :: heater_short, sit, shield_back heater_shield: its middle 14.8 cm off (tick 30), socket (0.4, -0.02, -0.01) (known: 14.8, before 14.8)
  [FAIL] NEW GB6 :: heater_short, gallop, stow_hip arming_sword: 11.6 cm under his skin (tick 225)
  [FAIL] GB2 :: heater_short, gallop, shield_back heater_shield: its middle 12.5 cm off (tick 235), socket (0.0, 0.0, 0.03) (known: 12.5, before 12.5)
  [FAIL] NEW GB6 :: buckler, walk, stow_hip arming_sword: 22.7 cm under his skin (tick 120)
  [FAIL] NEW GB6 :: buckler, run, stow_hip arming_sword: 21.3 cm under his skin (tick 10)
  [FAIL] NEW GB6 :: buckler, run, shield_back buckler: 4.8 cm under his skin (tick 35)
  [FAIL] NEW GB6 :: buckler, sprint, stow_hip arming_sword: 21.5 cm under his skin (tick 20)
  [FAIL] NEW GB6 :: buckler, sprint, shield_back buckler: 4.8 cm under his skin (tick 10)
  [FAIL] NEW GB6 :: buckler, back, stow_hip arming_sword: 17.1 cm under his skin (tick 100)
  [FAIL] NEW GB6 :: buckler, crouch, shield_back buckler: 4.8 cm under his skin (tick 15)
  [FAIL] NEW GB6 :: buckler, sneak, stow_hip arming_sword: 15.9 cm under his skin (tick 50)
  [FAIL] NEW GB6 :: buckler, sneak, shield_back buckler: 4.8 cm under his skin (tick 100)
  [FAIL] NEW GB6 :: buckler, swim, stow_hip arming_sword: 6.7 cm under his skin (tick 135)
  [FAIL] NEW GB6 :: buckler, halt, stow_hip arming_sword: 38.3 cm under his skin (tick 15)
  [FAIL] NEW GB6 :: buckler, trot, shield_back buckler: 4.8 cm under his skin (tick 70)
  [FAIL] NEW GB6 :: buckler, gallop, shield_back buckler: 4.8 cm under his skin (tick 50)
  [FAIL] NEW GB6 :: longsword_plate_cloak, walk, stow_back bastard_longsword: 10.5 cm under his skin (tick 15)
  [FAIL] NEW GB6 :: longsword_plate_cloak, run, stow_back bastard_longsword: 24.7 cm under his skin (tick 20)
  [FAIL] NEW GB6 :: longsword_plate_cloak, sprint, stow_back bastard_longsword: 35.1 cm under his skin (tick 10)
  [FAIL] NEW GB6 :: longsword_plate_cloak, back, stow_back bastard_longsword: 46.7 cm under his skin (tick 0)
  [FAIL] NEW GB6 :: longsword_plate_cloak, sneak, stow_back bastard_longsword: 7.6 cm under his skin (tick 15)
  [FAIL] NEW GB6 :: longsword_plate_cloak, sit, stow_back bastard_longsword: 12.1 cm under his skin (tick 5)
  [FAIL] NEW GB6 :: longsword_plate_cloak, fall, stow_back bastard_longsword: 4.3 cm under his skin (tick 20)
  [FAIL] NEW GB6 :: longsword_plate_cloak, swim, stow_back bastard_longsword: 10.3 cm under his skin (tick 140)
  [FAIL] NEW GB6 :: longsword_plate_cloak, halt, stow_back bastard_longsword: 19.8 cm under his skin (tick 10)
  [FAIL] NEW GB6 :: longsword_plate_cloak, trot, stow_back bastard_longsword: 30.4 cm under his skin (tick 115)
  [FAIL] NEW GB6 :: longsword_plate_cloak, gallop, stow_back bastard_longsword: 30.7 cm under his skin (tick 0)
  [FAIL] NEW GB6 :: spear_heater, back, shield_back heater_shield: 6.1 cm under his skin (tick 0)
  [FAIL] NEW GB2 :: spear_heater, sit, shield_back heater_shield: its middle 12.6 cm off (tick 5), socket (0.0, 0.08, 0.01)
  [FAIL] NEW GB2 :: spear_heater, swim, shield_back heater_shield: its middle 17.3 cm off (tick 35), socket (0.0, 0.0, -0.03)
  [FAIL] NEW GB6 :: bow_short, run, stow_back recurve_bow: 11.4 cm under his skin (tick 90)
  [FAIL] NEW GB6 :: bow_short, sprint, stow_back recurve_bow: 9.5 cm under his skin (tick 0)
  [FAIL] NEW GB6 :: bow_cloak, walk, stow_back recurve_bow: 15.5 cm under his skin (tick 10)
  [FAIL] NEW GB6 :: bow_cloak, run, stow_back recurve_bow: 29.3 cm under his skin (tick 15)
  [FAIL] NEW GB6 :: bow_cloak, sprint, stow_back recurve_bow: 36.7 cm under his skin (tick 70)
  [FAIL] NEW GB6 :: bow_cloak, back, stow_back recurve_bow: 54.2 cm under his skin (tick 0)
  [FAIL] NEW GB6 :: bow_cloak, crouch, stow_back recurve_bow: 4.7 cm under his skin (tick 20)
  [FAIL] NEW GB6 :: bow_cloak, sneak, stow_back recurve_bow: 11.5 cm under his skin (tick 15)
  [FAIL] NEW GB6 :: bow_cloak, sit, stow_back recurve_bow: 15.6 cm under his skin (tick 5)
  [FAIL] NEW GB6 :: bow_cloak, fall, stow_back recurve_bow: 8.7 cm under his skin (tick 20)
  [FAIL] NEW GB6 :: bow_cloak, swim, stow_back recurve_bow: 8.8 cm under his skin (tick 60)
  [FAIL] NEW GB6 :: bow_cloak, halt, stow_back recurve_bow: 28.5 cm under his skin (tick 10)
  [FAIL] NEW GB6 :: bow_cloak, trot, stow_back recurve_bow: 36.7 cm under his skin (tick 115)
  [FAIL] NEW GB6 :: bow_cloak, gallop, stow_back recurve_bow: 35.9 cm under his skin (tick 0)
  [FAIL] NEW GB6 :: bow_and_kite, stand, stow_hip arming_sword: 14.5 cm under his skin (tick 145)
  [FAIL] GB2 :: bow_and_kite, stand, shield_back kite_shield: its middle 13.1 cm off (tick 145), socket (0.0, 0.0, -0.01) (known: 15.9, before 15.9)
  [FAIL] NEW GB6 :: bow_and_kite, walk, stow_hip arming_sword: 20.9 cm under his skin (tick 120)
  [FAIL] NEW GB6 :: bow_and_kite, walk, shield_back kite_shield: 6.7 cm under his skin (tick 130)
  [FAIL] GB2 :: bow_and_kite, walk, shield_back kite_shield: its middle 14.8 cm off (tick 110), socket (0.0, 0.0, 0.0) (known: 16.3, before 16.3)
  [FAIL] NEW GB6 :: bow_and_kite, run, stow_hip arming_sword: 19.6 cm under his skin (tick 10)
  [FAIL] GB2 :: bow_and_kite, run, shield_back kite_shield: its middle 18.9 cm off (tick 0), socket (0.0, 0.0, -0.01) (known: 21.0, before 21.0)
  [FAIL] GB4 :: bow_and_kite, run, shield_back kite_shield: its middle 22.1 cm from his back (known: 24.4, before 24.4)
  [FAIL] NEW GB6 :: bow_and_kite, sprint, stow_hip arming_sword: 19.1 cm under his skin (tick 135)
  [FAIL] GB2 :: bow_and_kite, sprint, shield_back kite_shield: its middle 12.2 cm off (tick 55), socket (0.0, 0.0, 0.0) (known: 15.2, before 15.2)
  [FAIL] NEW GB6 :: bow_and_kite, back, stow_hip arming_sword: 18.6 cm under his skin (tick 55)
  [FAIL] NEW GB6 :: bow_and_kite, back, arms_back recurve_bow: 16.7 cm under his skin (tick 0)
  [FAIL] NEW GB6 :: bow_and_kite, back, shield_back kite_shield: 6.3 cm under his skin (tick 0)
  [FAIL] GB2 :: bow_and_kite, back, shield_back kite_shield: its middle 15.1 cm off (tick 0), socket (0.0, 0.0, -0.01) (known: 16.7, before 16.7)
  [FAIL] GB2 :: bow_and_kite, crouch, shield_back kite_shield: its middle 12.8 cm off (tick 90), socket (0.0, 0.04, 0.0) (known: 14.7, before 14.7)
  [FAIL] GB2 :: bow_and_kite, sneak, shield_back kite_shield: its middle 12.9 cm off (tick 130), socket (0.0, 0.06, 0.0) (known: 14.6, before 14.6)
  [FAIL] GB2 :: bow_and_kite, sit, shield_back kite_shield: its middle 15.0 cm off (tick 35), socket (0.4, 0.15, 0.04) (known: 25.2, before 25.0)
  [FAIL] GB2 :: bow_and_kite, fall, shield_back kite_shield: its middle 12.0 cm off (tick 5), socket (0.0, 0.0, 0.0) (known: 14.6, before 14.6)
  [FAIL] NEW GB6 :: bow_and_kite, swim, arms_back recurve_bow: 5.0 cm under his skin (tick 35)
  [FAIL] GB2 :: bow_and_kite, swim, shield_back kite_shield: its middle 15.0 cm off (tick 30), socket (0.0, 0.0, 0.0) (known: 16.2, before 16.2)
  [FAIL] GB2 :: bow_and_kite, halt, shield_back kite_shield: its middle 12.8 cm off (tick 0), socket (0.0, 0.0, 0.0) (known: 15.4, before 15.4)
  [FAIL] GB2 :: bow_and_kite, trot, shield_back kite_shield: its middle 12.0 cm off (tick 75), socket (0.0, 0.0, 0.0) (known: 14.7, before 14.7)
  [FAIL] NEW GB6 :: bow_and_kite, gallop, stow_hip arming_sword: 15.2 cm under his skin (tick 170)
  [FAIL] GB2 :: bow_and_kite, gallop, shield_back kite_shield: its middle 12.1 cm off (tick 125), socket (0.0, 0.0, 0.0) (known: 15.1, before 15.1)
  [FAIL] NEW GB6 :: dane_and_heater, stand, stow_hip arming_sword: 14.5 cm under his skin (tick 145)
  [FAIL] NEW GB6 :: dane_and_heater, walk, stow_hip arming_sword: 20.9 cm under his skin (tick 120)
  [FAIL] NEW GB6 :: dane_and_heater, run, stow_hip arming_sword: 19.7 cm under his skin (tick 115)
  [FAIL] NEW GB6 :: dane_and_heater, sprint, stow_hip arming_sword: 19.1 cm under his skin (tick 25)
  [FAIL] NEW GB6 :: dane_and_heater, back, stow_hip arming_sword: 18.6 cm under his skin (tick 55)
  [FAIL] NEW GB6 :: dane_and_heater, back, shield_back heater_shield: 4.7 cm under his skin (tick 0)
  [FAIL] NEW GB2 :: dane_and_heater, sit, shield_back heater_shield: its middle 13.6 cm off (tick 35), socket (0.37, 0.01, 0.01)
  [FAIL] NEW GB6 :: dane_and_heater, gallop, stow_hip arming_sword: 15.2 cm under his skin (tick 170)
GEAR ON BACK: 1456 checks, 195 failed
```

**test_board_air (once more) [--fixed-fps 60]** @ 277c4c8e (rc=6, 74 s)
```
  [FAIL] BA2 :: kite_shield +cloak, gallop: 44.1 cm of it in what is beneath
  [FAIL] BA2 :: kite_shield +bow +cloak, gallop: 40.6 cm of it in what is beneath
  [FAIL] BA2 :: heater_shield +cloak, gallop: 32.4 cm of it in what is beneath
  [FAIL] BA2 :: heater_shield +bow +cloak, gallop: 37.5 cm of it in what is beneath
  [FAIL] BA2 :: heater_shield +cloak, gallop: 32.4 cm of it in what is beneath
  [FAIL] BA2 :: heater_shield +bow +cloak, gallop: 37.4 cm of it in what is beneath
BOARD AIR: 96 checks, 6 failed, 8 open and known
```

**test_gear_on_back (once more) [--fixed-fps 60]** @ 277c4c8e (rc=1, 58 s)
```
  [FAIL] GB6 :: crossbow_and_heater, stand, stow_hip arming_sword: 14.5 cm under his skin (tick 145)
  [FAIL] GB6 :: crossbow_and_heater, run, stow_hip arming_sword: 20.2 cm under his skin (tick 55)
  [FAIL] GB6 :: crossbow_and_heater, swim, shield_back heater_shield: 4.2 cm under his skin (tick 145)
  [FAIL] GB6 :: crossbow_and_heater, gallop, stow_hip arming_sword: 15.4 cm under his skin (tick 260)
  [FAIL] GB6 :: crossbow_and_heater, gallop, shield_back heater_shield: 4.2 cm under his skin (tick 0)
  [FAIL] GB6 :: heater, stand, stow_hip arming_sword: 14.5 cm under his skin (tick 145)
  [FAIL] GB6 :: heater, run, stow_hip arming_sword: 20.2 cm under his skin (tick 55)
  [FAIL] GB6 :: heater, swim, shield_back heater_shield: 4.2 cm under his skin (tick 145)
  [FAIL] GB6 :: heater, gallop, stow_hip arming_sword: 15.4 cm under his skin (tick 260)
  [FAIL] GB6 :: heater, gallop, shield_back heater_shield: 4.2 cm under his skin (tick 0)
  [FAIL] GB6 :: kite_tall_plate, stand, stow_hip arming_sword: 18.9 cm under his skin (tick 145)
  [FAIL] GB6 :: kite_tall_plate, run, stow_hip arming_sword: 19.6 cm under his skin (tick 130)
  [FAIL] GB6 :: kite_tall_plate, sit, stow_hip arming_sword: 18.8 cm under his skin (tick 5)
  [FAIL] GB6 :: kite_tall_plate, gallop, stow_hip arming_sword: 15.6 cm under his skin (tick 260)
  [FAIL] GB6 :: longsword_plate_cloak, run, stow_back bastard_longsword: 23.7 cm under his skin (tick 15)
  [FAIL] GB6 :: longsword_plate_cloak, sit, stow_back bastard_longsword: 18.0 cm under his skin (tick 0)
  [FAIL] GB6 :: longsword_plate_cloak, swim, stow_back bastard_longsword: 10.2 cm under his skin (tick 145)
  [FAIL] GB6 :: longsword_plate_cloak, gallop, stow_back bastard_longsword: 34.1 cm under his skin (tick 115)
  [FAIL] GB6 :: bow_short, run, stow_back recurve_bow: 10.9 cm under his skin (tick 40)
GEAR ON BACK: 148 checks, 19 failed
```

**test_at_ease (once more) [--fixed-fps 60]** @ 277c4c8e (rc=1, 217 s)
```
  [FAIL] small: sit stow_hip is off the ground -- -2.1 cm
  [FAIL] tall: ride arms_hip touches him -- off him 5.8 cm (arming_sword heater_shield), into him 0.0 cm (war_hammer ; torso, -25 cm under the seat's middle)
  [FAIL] robe: run stow_hip touches him -- off him 3.2 cm (war_hammer ), into him 6.0 cm (battle_axe kite_shield; skirt, 36 cm under the seat's middle)
  [FAIL] robe: sprint stow_hip touches him -- off him 3.2 cm (war_hammer ), into him 5.9 cm (battle_axe kite_shield; skirt, 36 cm under the seat's middle)
  [FAIL] robe: sit stow_hip is off the ground -- -2.1 cm
```
