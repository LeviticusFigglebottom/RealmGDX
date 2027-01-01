# Result 0101_061743_weapons-table4-p4_gt10 (part, 2 to come, by GT10)
- branch: claude/prod-weapons-p4 @ d3ada151; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **0 suites green, 1 red at the first run, 2 runs to come** (repeats and base runs are not counted); SCRIPT ERROR lines: 0; leak or orphan lines: 0

**Taken by GT10, 06:19 UTC: table_gear_on_back, test_gear_on_back.** What is not named here is free.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_gear_on_back [--fixed-fps 60] | d3ada151 | **FAIL** rc=1 | 64 | 3.6 | 0 |

**test_gear_on_back [--fixed-fps 60]** @ d3ada151 (rc=1, 64 s)
```
  [FAIL] GB6 :: crossbow_and_heater, run, stow_hip arming_sword: 22.2 cm under his skin (tick 20)
  [FAIL] GB6 :: crossbow_and_heater, swim, stow_hip arming_sword: 6.7 cm under his skin (tick 135)
  [FAIL] GB6 :: crossbow_and_heater, swim, shield_back heater_shield: 4.2 cm under his skin (tick 145)
  [FAIL] GB6 :: crossbow_and_heater, gallop, stow_hip arming_sword: 34.9 cm under his skin (tick 15)
  [FAIL] GB6 :: crossbow_and_heater, gallop, shield_back heater_shield: 4.2 cm under his skin (tick 0)
  [FAIL] GB6 :: heater, run, stow_hip arming_sword: 22.2 cm under his skin (tick 20)
  [FAIL] GB6 :: heater, swim, stow_hip arming_sword: 6.7 cm under his skin (tick 135)
  [FAIL] GB6 :: heater, swim, shield_back heater_shield: 4.2 cm under his skin (tick 145)
  [FAIL] GB6 :: heater, gallop, stow_hip arming_sword: 34.9 cm under his skin (tick 15)
  [FAIL] GB6 :: heater, gallop, shield_back heater_shield: 4.2 cm under his skin (tick 0)
  [FAIL] GB6 :: kite_tall_plate, run, stow_hip arming_sword: 20.9 cm under his skin (tick 130)
  [FAIL] GB6 :: kite_tall_plate, swim, stow_hip arming_sword: 8.1 cm under his skin (tick 130)
  [FAIL] GB6 :: kite_tall_plate, gallop, stow_hip arming_sword: 36.7 cm under his skin (tick 15)
  [FAIL] GB6 :: longsword_plate_cloak, run, stow_back bastard_longsword: 23.4 cm under his skin (tick 15)
  [FAIL] GB6 :: longsword_plate_cloak, sit, stow_back bastard_longsword: 18.1 cm under his skin (tick 0)
  [FAIL] GB6 :: longsword_plate_cloak, swim, stow_back bastard_longsword: 10.2 cm under his skin (tick 145)
  [FAIL] GB6 :: longsword_plate_cloak, gallop, stow_back bastard_longsword: 34.0 cm under his skin (tick 115)
  [FAIL] GB6 :: bow_short, run, stow_back recurve_bow: 10.9 cm under his skin (tick 40)
GEAR ON BACK: 148 checks, 18 failed
```
