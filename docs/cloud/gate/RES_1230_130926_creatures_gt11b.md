# Result 1230_130926_creatures_gt11b (part, 1 to come, 13:52 UTC, by GT11's second session)
- branch: claude/prod-creatures-b12-lords @ f885ecef12; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, at most 3 jobs on 4 cores; as the CI runs a suite (its own --fixed-fps; a SCRIPT ERROR is red); a red runs once more alone
- first runs: **3 pass, 2 not**; SCRIPT ERROR lines, all runs: 0

Taken by GT11b, 13:16 UTC: the suites named here; what nobody has named is free.

Still to come: test_lord_bodies

| suite | commit | verdict | s | peak GB | SCRIPT ERROR | leak/orphan lines | jobs beside |
|---|---|---|---|---|---|---|---|
| test_big_foe_camera | f885ecef12 | RED | 42 | 3.1 | 0 | 0 | 2 |
| test_big_foe_camera (run 2, beside 1) | f885ecef12 | RED | 47 | 3.1 | 0 | 0 | 1 |
| test_every_script_loads | f885ecef12 | pass | 100 | 3.2 | 0 | 0 | 2 |
| test_lord_bodies | f885ecef12 | RED | 52 | 3.2 | 0 | 0 | 2 |
| test_vault_warden_body | f885ecef12 | pass | 34 | 3.1 | 0 | 0 | 2 |
| test_wide_bodies | f885ecef12 | pass | 434 | 3.5 | 0 | 0 | 2 |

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
BIG FOE CAMERA: 38 checks, 4 failed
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
BIG FOE CAMERA: 38 checks, 4 failed
```

### test_lord_bodies, run 1: RED (exit 1)
```
[FAIL] TOLD :: a quick blow is told by the body: it stands clear 0.4 s before it strikes - 71 strokes; ["smugglers rear of 0.66 s: 0.38", "boss_goblin_warchief rear2 of 0.74 s: 0.30", "boss_bandit_captain blow of 0.66 s: 0.36", "boss_barrow_king rear of 0.66 s: 0.38", "boss_cult_hierophant rear of 0.66 s: 0.38", "boss_deep_serpent rear of 0.66 s: 0.38", "boss_ember_wyrm rear of 0.66 s: 0.38", "bos
--- last lines
  [PASS] BLOOD :: the troll grows bloodier in steps and never red all over; the wolf does - 0.42, 4 steps
  [PASS] EVENT :: who comes back later finds him in stone where he went to his knees, and nobody who does not end so - (7.0, 2.0, -4.0)
  [PASS] EVENT :: he goes forward with his steps forward and gives ground with them backward - [0.52432737488677, -0.52422206923417] walk
SUMMARY 373 passed, 1 failed
```
