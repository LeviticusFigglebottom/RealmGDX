# Result 1230_104112_creatures_gt13 (finished, 10:49 UTC, by GT13)
- branch: claude/prod-creatures-b11 @ 5c76941452; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, run directly with the suite's own --fixed-fps, up to 3 other jobs beside
- **Taken by GT13, 10:42 UTC: test_big_foe_camera, test_big_foe_camera on 86ae59887d.** What is not named here is free.
- **0 pass, 2 not, 0 to come**; SCRIPT ERROR lines: 0; runs with leaks or orphans at exit: 0


- **test_big_foe_camera: 34 of 38, four BC1 rows** (smuggler_queen, deep_serpent, gaoler, den_mother), each hidden for a few looks with the lens at 0.8 m, mostly from behind (`rear2`). 86ae59887d has no such suite, so there is nothing to compare with.

| suite | commit | verdict | seconds | peak GB | jobs beside | SCRIPT ERROR |
|---|---|---|---|---|---|---|
| test_big_foe_camera | 5c76941452 | **red** | 63 | 3.1 | 1 | 0 |
| test_big_foe_camera on 86ae59887d | 86ae59887d | **red** | 4 | 0 | 1 | 0 |

### test_big_foe_camera
```
  [FAIL] BC1 :: smugglers x1.35 (smuggler_queen), 2.34 m, open: hidden 0 (chest to chest 5 of 36 winds-up), outside 0 (chest to chest 0), the head of the one he is locked on 0, of 210 free rear2 weapon_l 0.6 side -1 hidden at 0.8 m; free rear2 weapon_l 0.8 side -1 hidden at 0.8 m; free rear2 weapon_l 1.0 side -1 hidden at 0.8 m; free rear2 weapon_l 1.0 side 0 hidden at 0.8 m; 
  [FAIL] BC1 :: boss_deep_serpent x1.00 (deep_serpent), 2.55 m, open: hidden 1 (chest to chest 0 of 0 winds-up), outside 0 (chest to chest 0), the head of the one he is locked on 0, of 108 looks up rear2 none of ["tail7", "head"] 1.0 side 0 at 0.8 m; 
  [FAIL] BC1 :: rot_hulk x1.00 (gaoler), 2.55 m, open: hidden 1 (chest to chest 2 of 30 winds-up), outside 0 (chest to chest 0), the head of the one he is locked on 0, of 198 free rear2 weapon_l 0.6 side -1 hidden at 0.8 m; free rear2 weapon_l 0.8 side -1 hidden at 0.8 m; free rear2 weapon_l 1.0 side -1 hidden at 0.8 m; looks up rear2 weapon_l 0.6 side -1 hidden at 0.8 m; 
  [FAIL] BC1 :: boss_den_mother x1.00 (den_mother), 2.65 m, hall: hidden 2 (chest to chest 0 of 0 winds-up), outside 0 (chest to chest 3), the head of the one he is locked on 0, of 108 free rear2 none of ["fore_l2", "fore_r2", "head", "jaw"] 1.0 side -1 at 0.8 m; looks up rear2 none of ["fore_l2", "fore_r2", "head", "jaw"] 1.0 side -1 at 0.8 m; 
```

### test_big_foe_camera on 86ae59887d
```
FAIL no such suite on this commit
```
