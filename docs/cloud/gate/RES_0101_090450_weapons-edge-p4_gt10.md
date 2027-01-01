# Result 0101_090450_weapons-edge-p4_gt10 (part, 3 to come, by GT10)
- branch: claude/prod-weapons-scabbard @ a2762502; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **2 suites green, 1 red at the first run, 3 runs to come** (repeats and base runs are not counted); SCRIPT ERROR lines: 0; leak or orphan lines: 0

**Taken by GT10, 09:09 UTC: test_board_air, test_cloak_under_board, test_gear_through_play, test_arms_worn, test_every_script_loads.** What is not named here is free.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_board_air [--fixed-fps 60] | a2762502 | **FAIL** rc=3 | 74 | 3.7 | 0 |
| test_gear_through_play [--fixed-fps 60] | a2762502 | pass | 48 | 3.7 | 0 |
| test_arms_worn [--fixed-fps 60] | a2762502 | pass | 40 | 3.7 | 0 |

**test_board_air [--fixed-fps 60]** @ a2762502 (rc=3, 74 s)
```
  [FAIL] BA1 :: kite_shield +bow +cloak, stand: air under it 11.7 cm at the top, 5.5 in the middle, 18.5 at the foot; with no bow 5.0, 5.4, 15.0
  [FAIL] BA1 :: heater_shield +bow +cloak, stand: air under it 2.1 cm at the top, 8.7 in the middle, 18.7 at the foot; with no bow 1.2, 3.5, 18.5
  [FAIL] BA1 :: heater_shield +bow +cloak, stand: air under it 2.1 cm at the top, 8.7 in the middle, 18.7 at the foot; with no bow 1.2, 3.5, 18.5
BOARD AIR: 97 checks, 3 failed, 7 open and known
```
