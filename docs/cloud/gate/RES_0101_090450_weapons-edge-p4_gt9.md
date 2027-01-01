# Result 0101_090450_weapons-edge-p4_gt9 (part, 4 to come, by GT9)
- branch: claude/prod-weapons-scabbard @ a2762502; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **0 pass, 1 red, 4 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

**Taken by GT9, 09:08 UTC: test_board_air, test_cloak_under_board, test_gear_through_play, test_every_script_loads, test_arms_worn.** What is not named here is free.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_board_air [--fixed-fps 60] | a2762502 | **FAIL** rc=3 | 78 | 3.7 | 0 |

**test_board_air [--fixed-fps 60]** @ a2762502 (rc=3, 78 s)
```
  [FAIL] BA1 :: kite_shield +bow +cloak, stand: air under it 11.7 cm at the top, 5.5 in the middle, 18.5 at the foot; with no bow 5.0, 5.4, 15.0
  [FAIL] BA1 :: heater_shield +bow +cloak, stand: air under it 2.1 cm at the top, 8.7 in the middle, 18.7 at the foot; with no bow 1.2, 3.5, 18.5
  [FAIL] BA1 :: heater_shield +bow +cloak, stand: air under it 2.1 cm at the top, 8.7 in the middle, 18.7 at the foot; with no bow 1.2, 3.4, 18.4
BOARD AIR: 97 checks, 3 failed, 7 open and known
```
