# Result 0101_075354_motion-gown-p4_gt9 (FINAL, complete, by GT9)
- branch: claude/prod-motion-board-p4 @ 83268718; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **5 pass, 2 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

1 name(s) not on the branch, not run.

**Taken by GT9, 07:57 UTC: test_cloak_falls, test_cloak_rider, test_cloak_under_board, test_gear_on_back, test_roll_cloak, test_shoulder_closed, test_statures, test_every_script_loads.** What is not named here is free.

**test_cloak_falls: one fault, seen in both dresses, and an old one of the cloak lane:** CF7 at a walk (16.9 degrees, last link 1.8 more than the first, hem 121 mm). The same row was red with nearly the same figures on ff285d00 and on cloak5 and cloak9 (GT5, GT7), and green on batch 11 (968a66c2). So it does not come from the gown.

**test_cloak_under_board: 53 green, 11 red (91a5118e: 50 and 14; 8977da1c: 44 and 20). Every red row is now a roll;** run, walk and standing are clean. Green since 91a5118e: CB2 kite with mail (run, and the roll back) and CB2 short woman (going back). The same nine CB1 rows of the rolls stay (heater, kite, round; ahead, back, left), and CB2 for the short woman rolling ahead and to the left (calf 11.2 and 27.5 cm through the cloth). **The shield gives in every roll now (up to 0.16 rad; on 91a5118e mostly 0.00), and it changes next to nothing:** most cells of cloth before the shield, 91a5118e -> 83268718: heater ahead 205 -> 201, back 42 -> 42, left 23 -> 23; kite ahead 145 -> 142, back 127 -> 126, left 151 -> 152; round (short woman) ahead 238 -> 234, back 262 -> 257, left 7 -> 7. So the give alone does not cure the roll.

**test_statures is not on the branch under that name;** the lane asked for it again as test_cloak_statures (0101_075401), which runs here next.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_cloak_falls [--fixed-fps 60] | 83268718 | **FAIL** rc=1 | 62 | 3.8 | 0 |
| test_cloak_rider [--fixed-fps 60] | 83268718 | pass | 46 | 3.6 | 0 |
| test_cloak_under_board [--fixed-fps 60] | 83268718 | **FAIL** rc=1 | 357 | 3.8 | 0 |
| test_gear_on_back [--fixed-fps 60] | 83268718 | pass | 58 | 3.6 | 0 |
| test_roll_cloak | 83268718 | pass | 62 | 3.7 | 0 |
| test_shoulder_closed | 83268718 | pass | 413 | 3.9 | 0 |
| test_statures | 83268718 | **NOT RUN** | 0 |  | 0 |
| test_every_script_loads | 83268718 | pass | 142 | 3.6 | 0 |

**test_cloak_falls [--fixed-fps 60]** @ 83268718 (rc=1, 62 s)
```
  [FAIL] CF7 cloak, walk: it slants 16.9 degrees, its last link 1.8 more than its first; the hem swings 121 mm
  [FAIL] CF7 mail+cloak, walk: it slants 16.9 degrees, its last link 1.8 more than its first; the hem swings 121 mm
```

**test_cloak_under_board [--fixed-fps 60]** @ 83268718 (rc=1, 357 s)
```
  [FAIL] CB1 heater, roll_ahead: at most 201 cells of cloth before the shield, 16.3 cm (tick 16); a calf -13.1 cm through the cloth below it; the board gave 0.00 to 0.16 rad; as it was 8 cells, 9.7 cm, calf 3.0 cm; of the gown 6 cells at most, 0.3 on the mean (were 10, 0.6)
  [FAIL] CB1 heater, roll_back: at most 42 cells of cloth before the shield, 11.1 cm (tick 31); a calf 12.3 cm through the cloth below it; the board gave 0.00 to 0.16 rad; as it was 39 cells, 14.7 cm, calf 18.2 cm; of the gown 17 cells at most, 0.6 on the mean (were 19, 0.7)
  [FAIL] CB1 heater, roll_left: at most 23 cells of cloth before the shield, 7.7 cm (tick 17); a calf -4.9 cm through the cloth below it; the board gave 0.00 to 0.16 rad; as it was 22 cells, 7.3 cm, calf 12.9 cm; of the gown 20 cells at most, 0.6 on the mean (were 17, 1.0)
  [FAIL] CB1 kite, mail, roll_ahead: at most 142 cells of cloth before the shield, 14.8 cm (tick 17); a calf -14.8 cm through the cloth below it; the board gave 0.00 to 0.16 rad; as it was 161 cells, 12.8 cm, calf -8.1 cm; of the gown 7 cells at most, 0.2 on the mean (were 13, 0.5)
  [FAIL] CB1 kite, mail, roll_back: at most 126 cells of cloth before the shield, 17.9 cm (tick 14); a calf 8.8 cm through the cloth below it; the board gave 0.00 to 0.16 rad; as it was 158 cells, 19.1 cm, calf 8.1 cm; of the gown 20 cells at most, 0.6 on the mean (were 19, 0.5)
  [FAIL] CB1 kite, mail, roll_left: at most 152 cells of cloth before the shield, 14.6 cm (tick 18); a calf -2.8 cm through the cloth below it; the board gave 0.00 to 0.16 rad; as it was 140 cells, 13.8 cm, calf 3.6 cm; of the gown 18 cells at most, 0.6 on the mean (were 16, 0.6)
  [FAIL] CB1 round, short woman, roll_ahead: at most 234 cells of cloth before the shield, 21.4 cm (tick 17); a calf 11.2 cm through the cloth below it; the board gave 0.00 to 0.16 rad; as it was 229 cells, 18.5 cm, calf -6.8 cm; of the gown 11 cells at most, 0.7 on the mean (were 7, 0.1)
  [FAIL] CB2 round, short woman, roll_ahead: a calf 11.2 cm through the cloth, as it was -6.8
  [FAIL] CB1 round, short woman, roll_back: at most 257 cells of cloth before the shield, 28.2 cm (tick 15); a calf 4.9 cm through the cloth below it; the board gave 0.00 to 0.16 rad; as it was 217 cells, 22.1 cm, calf 8.9 cm; of the gown 21 cells at most, 0.6 on the mean (were 13, 0.3)
  [FAIL] CB1 round, short woman, roll_left: at most 7 cells of cloth before the shield, 11.1 cm (tick 18); a calf 27.5 cm through the cloth below it; the board gave 0.00 to 0.16 rad; as it was 5 cells, 1.9 cm, calf 8.4 cm; of the gown 17 cells at most, 1.0 on the mean (were 8, 0.3)
  [FAIL] CB2 round, short woman, roll_left: a calf 27.5 cm through the cloth, as it was 8.4
```

**test_statures** @ 83268718 (rc=-2, 0 s)
```
no such suite on this commit
```
