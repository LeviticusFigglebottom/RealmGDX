# Result 1230_143555_creatures_gt11b (whole, 14:39 UTC, by GT11's second session)
- branch: claude/prod-creatures-b12-lords @ e5132bff5f; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, at most 3 jobs on 4 cores; as the CI runs a suite (its own --fixed-fps; a SCRIPT ERROR is red); a red runs once more alone
- first runs: **1 pass, 1 not**; SCRIPT ERROR lines, all runs: 0

Taken by GT11b, 14:36 UTC: the suites named here; what nobody has named is free.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR | leak/orphan lines | jobs beside |
|---|---|---|---|---|---|---|---|
| test_big_foe_camera | e5132bff5f | RED | 51 | 3.1 | 0 | 0 | 1 |
| test_big_foe_camera (run 2, alone) | e5132bff5f | RED | 47 | 3.1 | 0 | 0 | 0 |
| test_lord_bodies | e5132bff5f | pass | 53 | 3.2 | 0 | 0 | 1 |

### test_big_foe_camera, run 1: RED (exit 4)
```
[FAIL] BC1 :: smugglers x1.35 (smuggler_queen), 2.34 m, open: hidden 0 (chest to chest 5 of 36 winds-up), outside 0 (chest to chest 0), the head of the one he is locked on 0, of 210 free rear2 weapon_l 0.6 side -1 hidden at 0.8 m; free rear2 weapon_l 0.8 side -1 hidden at 0.8 m; free rear2 weapon_l 1.0 side -1 hidden at 0.8 m; free rear2 weapon_l 1.0 side 0 hidden at 0.8 m;
[FAIL] BC1 :: boss_deep_serpent x1.00 (deep_serpent), 2.55 m, open: hidden 1 (chest to chest 0 of 0 winds-up), outside 0 (chest to chest 0), the head of the one he is locked on 0, of 108 looks up rear2 none of ["tail7", "head"] 1.0 side 0 at 0.8 m;
[FAIL] BC1 :: rot_hulk x1.00 (gaoler), 2.55 m, open: hidden 1 (chest to chest 2 of 30 winds-up), outside 0 (chest to chest 0), the head of the one he is locked on 0, of 198 free rear2 weapon_l 0.6 side -1 hidden at 0.8 m; free rear2 weapon_l 0.8 side -1 hidden at 0.8 m; free rear2 weapon_l 1.0 side -1 hidden at 0.8 m; looks up rear2 weapon_l 0.6 side -1 hidden at 0.8 m;
[FAIL] BC1 :: boss_den_mother x1.00 (den_mother), 2.65 m, hall: hidden 2 (chest to chest 0 of 0 winds-up), outside 0 (chest to chest 3), the head of the one he is locked on 0, of 108 free rear2 none of ["fore_l2", "fore_r2", "head", "jaw"] 1.0 side -1 at 0.8 m; looks up rear2 none of ["fore_l2", "fore_r2", "head", "jaw"] 1.0 side -1 at 0.8 m;
--- last lines
  [PASS] BC3 :: before a man: boom, shoulder, turn [4.0, 0.7, 0.3], as before [4.0, 0.7, 0.3]
  [PASS] BC4 :: a wall 2.1 m behind him: the lens 0.26 m before it, arm 4.51 (free 5.40)
  [PASS] BC5 :: he is gone: 1.00, then 0.00, turn 0.00
BIG FOE CAMERA: 42 checks, 4 failed
```

### test_big_foe_camera, run 2: RED (exit 4)
```
[FAIL] BC1 :: smugglers x1.35 (smuggler_queen), 2.34 m, open: hidden 0 (chest to chest 5 of 36 winds-up), outside 0 (chest to chest 0), the head of the one he is locked on 0, of 210 free rear2 weapon_l 0.6 side -1 hidden at 0.8 m; free rear2 weapon_l 0.8 side -1 hidden at 0.8 m; free rear2 weapon_l 1.0 side -1 hidden at 0.8 m; free rear2 weapon_l 1.0 side 0 hidden at 0.8 m;
[FAIL] BC1 :: boss_deep_serpent x1.00 (deep_serpent), 2.55 m, open: hidden 1 (chest to chest 0 of 0 winds-up), outside 0 (chest to chest 0), the head of the one he is locked on 0, of 108 looks up rear2 none of ["tail7", "head"] 1.0 side 0 at 0.8 m;
[FAIL] BC1 :: rot_hulk x1.00 (gaoler), 2.55 m, open: hidden 1 (chest to chest 2 of 30 winds-up), outside 0 (chest to chest 0), the head of the one he is locked on 0, of 198 free rear2 weapon_l 0.6 side -1 hidden at 0.8 m; free rear2 weapon_l 0.8 side -1 hidden at 0.8 m; free rear2 weapon_l 1.0 side -1 hidden at 0.8 m; looks up rear2 weapon_l 0.6 side -1 hidden at 0.8 m;
[FAIL] BC1 :: boss_den_mother x1.00 (den_mother), 2.65 m, hall: hidden 2 (chest to chest 0 of 0 winds-up), outside 0 (chest to chest 3), the head of the one he is locked on 0, of 108 free rear2 none of ["fore_l2", "fore_r2", "head", "jaw"] 1.0 side -1 at 0.8 m; looks up rear2 none of ["fore_l2", "fore_r2", "head", "jaw"] 1.0 side -1 at 0.8 m;
--- last lines
  [PASS] BC3 :: before a man: boom, shoulder, turn [4.0, 0.7, 0.3], as before [4.0, 0.7, 0.3]
  [PASS] BC4 :: a wall 2.1 m behind him: the lens 0.26 m before it, arm 4.51 (free 5.40)
  [PASS] BC5 :: he is gone: 1.00, then 0.00, turn 0.00
BIG FOE CAMERA: 42 checks, 4 failed
```
