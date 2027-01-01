# Result 0101_090450_weapons-edge-p4_gt10 (FINAL, complete, by GT10)
- branch: claude/prod-weapons-scabbard @ a2762502; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **3 suites green, 2 red at the first run, 0 runs to come** (repeats and base runs are not counted); SCRIPT ERROR lines: 0; leak or orphan lines: 0

**Taken by GT10, 09:09 UTC: test_board_air, test_cloak_under_board, test_gear_through_play, test_arms_worn, test_every_script_loads.** What is not named here is free.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_board_air [--fixed-fps 60] | a2762502 | **FAIL** rc=3 | 74 | 3.7 | 0 |
| test_cloak_under_board [--fixed-fps 60] | a2762502 | **FAIL** rc=1 | 345 | 3.7 | 0 |
| test_gear_through_play [--fixed-fps 60] | a2762502 | pass | 48 | 3.7 | 0 |
| test_arms_worn [--fixed-fps 60] | a2762502 | pass | 40 | 3.7 | 0 |
| test_every_script_loads | a2762502 | pass | 122 | 3.7 | 0 |
| test_board_air (once more) [--fixed-fps 60] | a2762502 | **FAIL** rc=3 | 72 | 3.7 | 0 |
| test_cloak_under_board (once more) [--fixed-fps 60] | a2762502 | **FAIL** rc=1 | 339 | 3.7 | 0 |

**test_board_air [--fixed-fps 60]** @ a2762502 (rc=3, 74 s)
```
  [FAIL] BA1 :: kite_shield +bow +cloak, stand: air under it 11.7 cm at the top, 5.5 in the middle, 18.5 at the foot; with no bow 5.0, 5.4, 15.0
  [FAIL] BA1 :: heater_shield +bow +cloak, stand: air under it 2.1 cm at the top, 8.7 in the middle, 18.7 at the foot; with no bow 1.2, 3.5, 18.5
  [FAIL] BA1 :: heater_shield +bow +cloak, stand: air under it 2.1 cm at the top, 8.7 in the middle, 18.7 at the foot; with no bow 1.2, 3.5, 18.5
BOARD AIR: 97 checks, 3 failed, 7 open and known
```

**test_cloak_under_board [--fixed-fps 60]** @ a2762502 (rc=1, 345 s)
```
  [FAIL] CB1 heater, roll_ahead: at most 201 cells of cloth before the shield, 16.4 cm (tick 16); a calf -13.1 cm through the cloth below it; the board gave 0.00 to 0.16 rad; as it was 8 cells, 9.7 cm, calf 3.0 cm; of the gown 6 cells at most, 0.3 on the mean (were 10, 0.6)
  [FAIL] CB1 heater, roll_back: at most 43 cells of cloth before the shield, 13.8 cm (tick 31); a calf 12.3 cm through the cloth below it; the board gave 0.00 to 0.16 rad; as it was 39 cells, 14.7 cm, calf 18.2 cm; of the gown 17 cells at most, 0.6 on the mean (were 19, 0.7)
  [FAIL] CB1 heater, roll_left: at most 25 cells of cloth before the shield, 7.7 cm (tick 17); a calf -4.9 cm through the cloth below it; the board gave 0.00 to 0.16 rad; as it was 22 cells, 7.3 cm, calf 13.0 cm; of the gown 20 cells at most, 0.6 on the mean (were 17, 1.0)
  [FAIL] CB1 kite, mail, roll_ahead: at most 160 cells of cloth before the shield, 16.1 cm (tick 17); a calf -14.8 cm through the cloth below it; the board gave 0.00 to 0.16 rad; as it was 161 cells, 12.8 cm, calf -8.1 cm; of the gown 7 cells at most, 0.2 on the mean (were 13, 0.5)
  [FAIL] CB1 kite, mail, roll_back: at most 193 cells of cloth before the shield, 18.2 cm (tick 13); a calf 9.3 cm through the cloth below it; the board gave 0.00 to 0.16 rad; as it was 158 cells, 19.1 cm, calf 8.1 cm; of the gown 20 cells at most, 0.5 on the mean (were 19, 0.5)
  [FAIL] CB1 kite, mail, roll_left: at most 151 cells of cloth before the shield, 16.3 cm (tick 18); a calf -2.8 cm through the cloth below it; the board gave 0.00 to 0.16 rad; as it was 140 cells, 13.8 cm, calf 3.6 cm; of the gown 18 cells at most, 0.6 on the mean (were 16, 0.6)
  [FAIL] CB1 round, short woman, roll_ahead: at most 234 cells of cloth before the shield, 21.4 cm (tick 17); a calf 11.2 cm through the cloth below it; the board gave 0.00 to 0.16 rad; as it was 229 cells, 18.5 cm, calf -6.8 cm; of the gown 12 cells at most, 0.7 on the mean (were 7, 0.1)
  [FAIL] CB2 round, short woman, roll_ahead: a calf 11.2 cm through the cloth, as it was -6.8
  [FAIL] CB1 round, short woman, roll_back: at most 257 cells of cloth before the shield, 28.2 cm (tick 15); a calf 4.9 cm through the cloth below it; the board gave 0.00 to 0.16 rad; as it was 217 cells, 22.1 cm, calf 8.8 cm; of the gown 21 cells at most, 0.6 on the mean (were 13, 0.3)
  [FAIL] CB1 round, short woman, roll_left: at most 7 cells of cloth before the shield, 9.1 cm (tick 18); a calf 27.5 cm through the cloth below it; the board gave 0.00 to 0.16 rad; as it was 5 cells, 1.9 cm, calf 8.4 cm; of the gown 17 cells at most, 1.0 on the mean (were 8, 0.3)
  [FAIL] CB2 round, short woman, roll_left: a calf 27.5 cm through the cloth, as it was 8.4
```

**test_board_air (once more) [--fixed-fps 60]** @ a2762502 (rc=3, 72 s)
```
  [FAIL] BA1 :: kite_shield +bow +cloak, stand: air under it 11.7 cm at the top, 5.5 in the middle, 18.5 at the foot; with no bow 5.0, 5.5, 15.0
  [FAIL] BA1 :: heater_shield +bow +cloak, stand: air under it 2.1 cm at the top, 8.7 in the middle, 18.7 at the foot; with no bow 1.2, 3.5, 18.5
  [FAIL] BA1 :: heater_shield +bow +cloak, stand: air under it 2.1 cm at the top, 8.7 in the middle, 18.7 at the foot; with no bow 1.2, 3.5, 18.5
BOARD AIR: 97 checks, 3 failed, 7 open and known
```

**test_cloak_under_board (once more) [--fixed-fps 60]** @ a2762502 (rc=1, 339 s)
```
  [FAIL] CB1 heater, roll_ahead: at most 201 cells of cloth before the shield, 16.4 cm (tick 16); a calf -13.1 cm through the cloth below it; the board gave 0.00 to 0.16 rad; as it was 8 cells, 9.7 cm, calf 3.0 cm; of the gown 6 cells at most, 0.3 on the mean (were 10, 0.6)
  [FAIL] CB1 heater, roll_back: at most 42 cells of cloth before the shield, 13.8 cm (tick 31); a calf 12.3 cm through the cloth below it; the board gave 0.00 to 0.16 rad; as it was 39 cells, 14.7 cm, calf 18.2 cm; of the gown 17 cells at most, 0.6 on the mean (were 19, 0.7)
  [FAIL] CB1 heater, roll_left: at most 25 cells of cloth before the shield, 7.7 cm (tick 17); a calf -4.9 cm through the cloth below it; the board gave 0.00 to 0.16 rad; as it was 22 cells, 7.3 cm, calf 12.9 cm; of the gown 20 cells at most, 0.6 on the mean (were 17, 1.0)
  [FAIL] CB1 kite, mail, roll_ahead: at most 160 cells of cloth before the shield, 16.1 cm (tick 17); a calf -14.8 cm through the cloth below it; the board gave 0.00 to 0.16 rad; as it was 161 cells, 12.8 cm, calf -8.1 cm; of the gown 7 cells at most, 0.2 on the mean (were 13, 0.5)
  [FAIL] CB1 kite, mail, roll_back: at most 193 cells of cloth before the shield, 18.2 cm (tick 13); a calf 9.3 cm through the cloth below it; the board gave 0.00 to 0.16 rad; as it was 158 cells, 19.1 cm, calf 8.1 cm; of the gown 20 cells at most, 0.5 on the mean (were 19, 0.5)
  [FAIL] CB1 kite, mail, roll_left: at most 151 cells of cloth before the shield, 16.3 cm (tick 18); a calf -2.8 cm through the cloth below it; the board gave 0.00 to 0.16 rad; as it was 140 cells, 13.8 cm, calf 3.6 cm; of the gown 18 cells at most, 0.6 on the mean (were 16, 0.6)
  [FAIL] CB1 round, short woman, roll_ahead: at most 234 cells of cloth before the shield, 21.4 cm (tick 17); a calf 11.2 cm through the cloth below it; the board gave 0.00 to 0.16 rad; as it was 229 cells, 18.5 cm, calf -6.8 cm; of the gown 11 cells at most, 0.7 on the mean (were 7, 0.1)
  [FAIL] CB2 round, short woman, roll_ahead: a calf 11.2 cm through the cloth, as it was -6.8
  [FAIL] CB1 round, short woman, roll_back: at most 257 cells of cloth before the shield, 28.2 cm (tick 15); a calf 4.9 cm through the cloth below it; the board gave 0.00 to 0.16 rad; as it was 217 cells, 22.1 cm, calf 8.8 cm; of the gown 21 cells at most, 0.6 on the mean (were 13, 0.3)
  [FAIL] CB1 round, short woman, roll_left: at most 7 cells of cloth before the shield, 9.1 cm (tick 18); a calf 27.5 cm through the cloth below it; the board gave 0.00 to 0.16 rad; as it was 5 cells, 1.9 cm, calf 8.4 cm; of the gown 17 cells at most, 1.0 on the mean (were 8, 0.3)
  [FAIL] CB2 round, short woman, roll_left: a calf 27.5 cm through the cloth, as it was 8.4
```
