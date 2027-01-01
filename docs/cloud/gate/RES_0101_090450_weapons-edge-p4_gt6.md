# Result 0101_090450_weapons-edge-p4_gt6 (FINAL, complete, by GT6)
- branch: claude/prod-weapons-scabbard @ a2762502; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **0 pass, 1 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

taken by GT6: suites table_gear_on_back, 09:07 UTC. **What is not named here is free.**

**table_gear_on_back on a2762502: 1297 checks, 29 red, 20 known and 9 new, as many as on feaf9bd9 before it, but not the same nine.**
- **Gone:** the kite's middle 14.6 cm off a seated man with a cloak (two rows, with and without what is beneath).
- **Come instead, both the seated man with crossbow, kite and cloak: the thing beneath the board, `arms_back recurve_bow`, is 13.6 cm off him at the nearest (GB1) and 19.4 cm in its middle (GB2), socket (0.03, 0.18, 0.04).** So where the board's upper edge now stays on him, what hangs under it has moved away.
- **Unchanged, seven:** kite over cloak at a gallop 12.8 (two rows), heater over cloak seated 12.4 (was 12.5), the sword of the heater's man lying on his back 6.4, bastard longsword swimming 8.0 under his skin, recurve bow under the cloak swimming 8.0 and at a gallop 6.0.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| table_gear_on_back [--fixed-fps 60] | a2762502 | **FAIL** rc=1 | 205 | 3.7 | 0 |

**table_gear_on_back [--fixed-fps 60]** @ a2762502 (rc=1, 205 s)
```
  [FAIL] NEW GB1 :: crossbow_and_kite_cloak, sit, arms_back recurve_bow: 13.6 cm off at the nearest (tick 20)
  [FAIL] NEW GB2 :: crossbow_and_kite_cloak, sit, arms_back recurve_bow: its middle 19.4 cm off (tick 45), socket (0.03, 0.18, 0.04)
  [FAIL] NEW GB2 :: crossbow_and_kite_cloak, gallop, shield_back kite_shield: its middle 12.8 cm off (tick 95), socket (0.0, 0.01, 0.01)
  [FAIL] NEW GB2 :: kite_cloak, gallop, shield_back kite_shield: its middle 12.8 cm off (tick 95), socket (0.0, 0.01, 0.01)
  [FAIL] GB1 :: heater_cloak, walk, stow_hip arming_sword: 6.8 cm off at the nearest (tick 125) (known: 6.8, before 0.0)
  [FAIL] NEW GB1 :: heater_cloak, back, stow_hip arming_sword: 6.4 cm off at the nearest (tick 75)
  [FAIL] NEW GB2 :: heater_cloak, sit, shield_back heater_shield: its middle 12.4 cm off (tick 20), socket (0.35, -0.06, 0.01)
  [FAIL] GB2 :: heater_short, sit, shield_back heater_shield: its middle 14.8 cm off (tick 30), socket (0.4, -0.02, -0.01) (known: 14.8, before 14.8)
  [FAIL] GB2 :: heater_short, gallop, shield_back heater_shield: its middle 12.5 cm off (tick 235), socket (0.0, 0.0, 0.03) (known: 12.5, before 12.5)
  [FAIL] NEW GB6 :: longsword_plate_cloak, swim, stow_back bastard_longsword: 8.0 cm under his skin (tick 110)
  [FAIL] GB2 :: spear_heater, sit, shield_back heater_shield: its middle 12.6 cm off (tick 5), socket (0.0, 0.08, 0.01) (known: 12.6, before 0.0)
  [FAIL] GB2 :: spear_heater, swim, shield_back heater_shield: its middle 17.3 cm off (tick 35), socket (0.0, 0.0, -0.03) (known: 17.3, before 14.4)
  [FAIL] NEW GB6 :: bow_cloak, swim, stow_back recurve_bow: 8.0 cm under his skin (tick 105)
  [FAIL] NEW GB6 :: bow_cloak, gallop, stow_back recurve_bow: 6.0 cm under his skin (tick 155)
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
GEAR ON BACK: 1297 checks, 29 failed
```

table_gear_on_back [--fixed-fps 60] @ a2762502, lines asked for:
```
  [FAIL] NEW GB1 :: crossbow_and_kite_cloak, sit, arms_back recurve_bow: 13.6 cm off at the nearest (tick 20)
  [FAIL] NEW GB2 :: crossbow_and_kite_cloak, sit, arms_back recurve_bow: its middle 19.4 cm off (tick 45), socket (0.03, 0.18, 0.04)
  [FAIL] NEW GB2 :: crossbow_and_kite_cloak, gallop, shield_back kite_shield: its middle 12.8 cm off (tick 95), socket (0.0, 0.01, 0.01)
  [FAIL] NEW GB2 :: kite_cloak, gallop, shield_back kite_shield: its middle 12.8 cm off (tick 95), socket (0.0, 0.01, 0.01)
  [FAIL] NEW GB1 :: heater_cloak, back, stow_hip arming_sword: 6.4 cm off at the nearest (tick 75)
  [FAIL] NEW GB2 :: heater_cloak, sit, shield_back heater_shield: its middle 12.4 cm off (tick 20), socket (0.35, -0.06, 0.01)
  [FAIL] NEW GB6 :: longsword_plate_cloak, swim, stow_back bastard_longsword: 8.0 cm under his skin (tick 110)
  [FAIL] NEW GB6 :: bow_cloak, swim, stow_back recurve_bow: 8.0 cm under his skin (tick 105)
  [FAIL] NEW GB6 :: bow_cloak, gallop, stow_back recurve_bow: 6.0 cm under his skin (tick 155)
GEAR ON BACK: 1297 checks, 29 failed
```
