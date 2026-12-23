# Result 1223_165255_creatures (part, 10 to come, 17:17 UTC, by GT3)
- branch: claude/prod-roost-beast @ 2a274c785; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**test_lord_fights is not in the tree at 2a274c78; it lives on claude/prod-lord-probe only.** I run that branch's file (642e7f5a) here as a scratch copy, uncommitted; its row is named .borrowed. If it leans on code of the probe branch that this tree lacks, I say so and give no verdict. The nine others run as asked, and test_big_foe_camera besides (this commit changes it).

0 pass, 1 not; SCRIPT ERROR lines 0; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_big_foe_camera | **red** | 66 | 1.9 | 2 |

test_big_foe_camera:
```
  [FAIL] BC1 :: boss_den_mother x1.00 (den_mother), 2.65 m, open: hidden 6 (chest to chest 0 of 0 winds-up), outside 0 (chest to chest 0), the head of the one he is locked on 0, of 99 free rear2 none of ["fore_l2", "fore_r2", "head"] 0.6 side -1 at 0.8 m; free rear2 none of ["fore_l2", "fore_r2", "head"] 0.8 side -1 at 0.8 m; free rear2 none of ["fore_l2", "fore_r2", "head"] 1.0 side -1 at 0.8 m; 
  [FAIL] BC1 :: boss_den_mother x1.35 (den_mother), 3.58 m, open: hidden 6 (chest to chest 0 of 0 winds-up), outside 0 (chest to chest 0), the head of the one he is locked on 0, of 99 free rear2 none of ["fore_l2", "fore_r2", "head"] 0.6 side -1 at 0.8 m; free rear2 none of ["fore_l2", "fore_r2", "head"] 0.8 side -1 at 0.8 m; free rear2 none of ["fore_l2", "fore_r2", "head"] 1.0 side -1 at 0.8 m; 
  [FAIL] BC1 :: boss_ember_wyrm x1.35 (ember_wyrm), 3.16 m, open: hidden 1 (chest to chest 0 of 0 winds-up), outside 0 (chest to chest 0), the head of the one he is locked on 0, of 108 looks up rear2 none of ["arm2_l", "arm2_r", "head"] 1.0 side -1 at 0.8 m; 
  [FAIL] BC1 :: boss_den_mother x1.00 (den_mother), 2.65 m, hall: hidden 5 (chest to chest 0 of 0 winds-up), outside 0 (chest to chest 5), the head of the one he is locked on 0, of 99 free rear2 none of ["fore_l2", "fore_r2", "head"] 0.6 side -1 at 0.8 m; free rear2 none of ["fore_l2", "fore_r2", "head"] 0.8 side -1 at 0.8 m; looks up rear2 none of ["fore_l2", "fore_r2", "head"] 0.6 side -1 at 0.8
  [FAIL] BC1 :: boss_den_mother x1.35 (den_mother), 3.58 m, hall: hidden 6 (chest to chest 0 of 0 winds-up), outside 0 (chest to chest 3), the head of the one he is locked on 0, of 99 free rear2 none of ["fore_l2", "fore_r2", "head"] 0.6 side -1 at 0.8 m; free rear2 none of ["fore_l2", "fore_r2", "head"] 0.8 side -1 at 0.8 m; free rear2 none of ["fore_l2", "fore_r2", "head"] 1.0 side -1 at 0.8 m; 
  [FAIL] BC1 :: boss_ember_wyrm x1.35 (ember_wyrm), 3.16 m, hall: hidden 1 (chest to chest 0 of 0 winds-up), outside 0 (chest to chest 2), the head of the one he is locked on 0, of 108 looks up rear2 none of ["arm2_l", "arm2_r", "head"] 1.0 side -1 at 0.8 m; locked rear2 none of ["arm2_l", "arm2_r", "head"] 0.6 side 1 at 0.8 m; locked rear2 none of ["arm2_l", "arm2_r", "head"] 0.8 side 1 at 0.8 m;
```
