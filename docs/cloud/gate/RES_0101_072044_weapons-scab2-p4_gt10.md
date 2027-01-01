# Result 0101_072044_weapons-scab2-p4_gt10 (part, 5 to come, by GT10)
- branch: claude/prod-weapons-p4 @ 277c4c8e; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **2 suites green, 1 red at the first run, 5 runs to come** (repeats and base runs are not counted); SCRIPT ERROR lines: 0; leak or orphan lines: 1

1 name(s) not on the commit asked, not run.

**Taken by GT10, 07:38 UTC: test_board_air, test_gear_on_back, test_arms_worn, test_ride_pose, test_at_ease, test_list_guard.** What is not named here is free.
**Taken by GT10, 07:39 UTC: probe_scabbard, table_gear_on_back.** What is not named here is free.
probe_scabbard and table_gear_on_back are measurements: their rc is no verdict.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_board_air [--fixed-fps 60] | 277c4c8e | **FAIL** rc=6 | 76 | 3.6 | 0 |
| test_arms_worn [--fixed-fps 60] | 277c4c8e | pass | 40 | 3.3 | 0 |
| test_ride_pose | 277c4c8e | pass | 44 | 3.5 | 0 |
| test_list_guard | 277c4c8e | **NOT RUN** | 0 |  | 0 |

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

**test_list_guard** @ 277c4c8e (rc=-2, 0 s)
```
no such suite on this commit
```
