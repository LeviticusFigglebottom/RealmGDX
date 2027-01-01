# Result 0101_072044_weapons-scab2-p4_gt10 (part, 4 to come, by GT10)
- branch: claude/prod-weapons-p4 @ 277c4c8e; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **2 suites green, 4 red at the first run, 4 runs to come** (repeats and base runs are not counted); SCRIPT ERROR lines: 0; leak or orphan lines: 1

1 name(s) not on the commit asked, not run.

**Taken by GT10, 07:38 UTC: test_board_air, test_gear_on_back, test_arms_worn, test_ride_pose, test_at_ease, test_list_guard.** What is not named here is free.
**Taken by GT10, 07:39 UTC: probe_scabbard, table_gear_on_back.** What is not named here is free.
probe_scabbard and table_gear_on_back are measurements: their rc is no verdict.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_board_air [--fixed-fps 60] | 277c4c8e | **FAIL** rc=6 | 76 | 3.6 | 0 |
| test_gear_on_back [--fixed-fps 60] | 277c4c8e | **FAIL** rc=1 | 60 | 3.6 | 0 |
| test_arms_worn [--fixed-fps 60] | 277c4c8e | pass | 40 | 3.3 | 0 |
| test_ride_pose | 277c4c8e | pass | 44 | 3.5 | 0 |
| test_at_ease [--fixed-fps 60] | 277c4c8e | **FAIL** rc=1 | 210 | 3.6 | 0 |
| test_list_guard | 277c4c8e | **NOT RUN** | 0 |  | 0 |
| probe_scabbard [--fixed-fps 60] | 277c4c8e | **FAIL** rc=1 | 70 | 3.6 | 0 |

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
