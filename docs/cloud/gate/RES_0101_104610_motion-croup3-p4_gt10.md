# Result 0101_104610_motion-croup3-p4_gt10 (FINAL, complete, by GT10)
- branch: claude/prod-motion-croup-p4 @ 053d3d8a; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **7 suites green, 1 red at the first run, 0 runs to come** (repeats and base runs are not counted); SCRIPT ERROR lines: 0; leak or orphan lines: 0

1 name(s) not on the commit asked, not run.

**Taken by GT10, 10:47 UTC: test_cloak_rider, test_cloak_under_board, test_roll_cloak, test_cloak_statures, test_gear_on_back, test_arms_worn, test_shoulder_closed, test_rider, test_every_script_loads.** What is not named here is free.
test_rider: no such suite on this commit. test_cloak_under_board: see the rows below against your known ones.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_cloak_rider [--fixed-fps 60] | 053d3d8a | pass | 44 | 3.6 | 0 |
| test_cloak_under_board [--fixed-fps 60] | 053d3d8a | **FAIL** rc=1 | 347 | 3.8 | 0 |
| test_roll_cloak | 053d3d8a | pass | 60 | 3.7 | 0 |
| test_cloak_statures [--fixed-fps 60] | 053d3d8a | pass | 84 | 3.9 | 0 |
| test_gear_on_back [--fixed-fps 60] | 053d3d8a | pass | 56 | 3.6 | 0 |
| test_arms_worn [--fixed-fps 60] | 053d3d8a | pass | 38 | 3.7 | 0 |
| test_shoulder_closed | 053d3d8a | pass | 387 | 3.9 | 0 |
| test_rider | 053d3d8a | **NOT RUN** | 0 |  | 0 |
| test_every_script_loads | 053d3d8a | pass | 122 | 3.6 | 0 |
| test_cloak_under_board (once more) [--fixed-fps 60] | 053d3d8a | **FAIL** rc=1 | 395 | 3.8 | 0 |

**test_cloak_under_board [--fixed-fps 60]** @ 053d3d8a (rc=1, 347 s)
```
  [FAIL] CB1 heater, roll_ahead: at most 201 cells of cloth before the shield, 16.3 cm (tick 16); a calf -13.1 cm through the cloth below it; the board gave 0.00 to 0.16 rad; as it was 8 cells, 9.7 cm, calf 3.0 cm; of the gown 6 cells at most, 0.3 on the mean (were 10, 0.6)
  [FAIL] CB1 heater, roll_back: at most 42 cells of cloth before the shield, 11.1 cm (tick 31); a calf 12.3 cm through the cloth below it; the board gave 0.00 to 0.16 rad; as it was 39 cells, 14.7 cm, calf 18.2 cm; of the gown 17 cells at most, 0.6 on the mean (were 19, 0.7)
  [FAIL] CB1 heater, roll_left: at most 23 cells of cloth before the shield, 7.7 cm (tick 17); a calf -4.9 cm through the cloth below it; the board gave 0.00 to 0.16 rad; as it was 22 cells, 7.3 cm, calf 12.9 cm; of the gown 20 cells at most, 0.6 on the mean (were 17, 1.0)
  [FAIL] CB1 kite, mail, roll_ahead: at most 143 cells of cloth before the shield, 14.8 cm (tick 17); a calf -14.8 cm through the cloth below it; the board gave 0.00 to 0.16 rad; as it was 161 cells, 12.8 cm, calf -7.7 cm; of the gown 7 cells at most, 0.2 on the mean (were 13, 0.5)
  [FAIL] CB1 kite, mail, roll_back: at most 126 cells of cloth before the shield, 17.9 cm (tick 14); a calf 8.8 cm through the cloth below it; the board gave 0.00 to 0.16 rad; as it was 158 cells, 19.1 cm, calf 8.1 cm; of the gown 20 cells at most, 0.6 on the mean (were 19, 0.5)
  [FAIL] CB1 kite, mail, roll_left: at most 152 cells of cloth before the shield, 14.6 cm (tick 18); a calf -2.8 cm through the cloth below it; the board gave 0.00 to 0.16 rad; as it was 140 cells, 13.8 cm, calf 3.6 cm; of the gown 18 cells at most, 0.6 on the mean (were 16, 0.6)
  [FAIL] CB1 round, short woman, roll_ahead: at most 234 cells of cloth before the shield, 21.4 cm (tick 17); a calf 11.2 cm through the cloth below it; the board gave 0.00 to 0.16 rad; as it was 229 cells, 18.5 cm, calf -6.8 cm; of the gown 12 cells at most, 0.7 on the mean (were 7, 0.1)
  [FAIL] CB2 round, short woman, roll_ahead: a calf 11.2 cm through the cloth, as it was -6.8
  [FAIL] CB1 round, short woman, roll_back: at most 257 cells of cloth before the shield, 28.2 cm (tick 15); a calf 4.9 cm through the cloth below it; the board gave 0.00 to 0.16 rad; as it was 217 cells, 22.1 cm, calf 8.9 cm; of the gown 21 cells at most, 0.6 on the mean (were 13, 0.3)
  [FAIL] CB1 round, short woman, roll_left: at most 7 cells of cloth before the shield, 11.1 cm (tick 18); a calf 27.5 cm through the cloth below it; the board gave 0.00 to 0.16 rad; as it was 5 cells, 1.9 cm, calf 8.4 cm; of the gown 17 cells at most, 1.0 on the mean (were 8, 0.3)
  [FAIL] CB2 round, short woman, roll_left: a calf 27.5 cm through the cloth, as it was 8.4
```

**test_rider** @ 053d3d8a (rc=-2, 0 s)
```
no such suite on this commit
```

**test_cloak_under_board (once more) [--fixed-fps 60]** @ 053d3d8a (rc=1, 395 s)
```
  [FAIL] CB1 heater, roll_ahead: at most 201 cells of cloth before the shield, 16.3 cm (tick 16); a calf -13.1 cm through the cloth below it; the board gave 0.00 to 0.16 rad; as it was 8 cells, 9.7 cm, calf 3.0 cm; of the gown 6 cells at most, 0.3 on the mean (were 10, 0.6)
  [FAIL] CB1 heater, roll_back: at most 42 cells of cloth before the shield, 11.1 cm (tick 31); a calf 12.3 cm through the cloth below it; the board gave 0.00 to 0.16 rad; as it was 39 cells, 14.7 cm, calf 18.2 cm; of the gown 17 cells at most, 0.6 on the mean (were 19, 0.7)
  [FAIL] CB1 heater, roll_left: at most 23 cells of cloth before the shield, 7.7 cm (tick 17); a calf -4.9 cm through the cloth below it; the board gave 0.00 to 0.16 rad; as it was 22 cells, 7.3 cm, calf 13.0 cm; of the gown 20 cells at most, 0.6 on the mean (were 17, 1.0)
  [FAIL] CB1 kite, mail, roll_ahead: at most 142 cells of cloth before the shield, 14.8 cm (tick 17); a calf -14.8 cm through the cloth below it; the board gave 0.00 to 0.16 rad; as it was 161 cells, 12.8 cm, calf -7.7 cm; of the gown 7 cells at most, 0.2 on the mean (were 13, 0.5)
  [FAIL] CB1 kite, mail, roll_back: at most 126 cells of cloth before the shield, 17.9 cm (tick 14); a calf 9.3 cm through the cloth below it; the board gave 0.00 to 0.16 rad; as it was 158 cells, 19.1 cm, calf 8.1 cm; of the gown 20 cells at most, 0.6 on the mean (were 19, 0.5)
  [FAIL] CB1 kite, mail, roll_left: at most 152 cells of cloth before the shield, 14.6 cm (tick 18); a calf -2.8 cm through the cloth below it; the board gave 0.00 to 0.16 rad; as it was 140 cells, 13.8 cm, calf 3.6 cm; of the gown 18 cells at most, 0.6 on the mean (were 16, 0.6)
  [FAIL] CB1 round, short woman, roll_ahead: at most 234 cells of cloth before the shield, 21.4 cm (tick 17); a calf 11.2 cm through the cloth below it; the board gave 0.00 to 0.16 rad; as it was 229 cells, 18.5 cm, calf -6.8 cm; of the gown 11 cells at most, 0.7 on the mean (were 7, 0.1)
  [FAIL] CB2 round, short woman, roll_ahead: a calf 11.2 cm through the cloth, as it was -6.8
  [FAIL] CB1 round, short woman, roll_back: at most 257 cells of cloth before the shield, 28.2 cm (tick 15); a calf 4.9 cm through the cloth below it; the board gave 0.00 to 0.16 rad; as it was 217 cells, 22.1 cm, calf 8.9 cm; of the gown 21 cells at most, 0.6 on the mean (were 13, 0.3)
  [FAIL] CB1 round, short woman, roll_left: at most 7 cells of cloth before the shield, 11.1 cm (tick 18); a calf 27.5 cm through the cloth below it; the board gave 0.00 to 0.16 rad; as it was 5 cells, 1.9 cm, calf 8.4 cm; of the gown 17 cells at most, 1.0 on the mean (were 8, 0.3)
  [FAIL] CB2 round, short woman, roll_left: a calf 27.5 cm through the cloth, as it was 8.4
```
