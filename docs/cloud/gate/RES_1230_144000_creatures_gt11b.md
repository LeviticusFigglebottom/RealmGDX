# Result 1230_144000_creatures_gt11b (whole, 15:00 UTC, by GT11's second session)
- branch: claude/prod-creatures-lenstrial @ f3c60c6ff9; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, at most 3 jobs on 4 cores; as the CI runs a suite (its own --fixed-fps; a SCRIPT ERROR is red); a red runs once more alone
- first runs: **1 pass, 1 not**; SCRIPT ERROR lines, all runs: 0

Taken by GT11b, 14:40 UTC: the suites named here; what nobody has named is free.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR | leak/orphan lines | jobs beside |
|---|---|---|---|---|---|---|---|
| test_big_foe_camera | f3c60c6ff9 | RED | 46 | 3.2 | 0 | 0 | 1 |
| test_big_foe_camera (run 2, alone) | f3c60c6ff9 | RED | 55 | 3.2 | 0 | 0 | 0 |
| test_lord_bodies | f3c60c6ff9 | pass | 58 | 3.2 | 0 | 0 | 1 |

### test_big_foe_camera, run 1: RED (exit 1)
```
[FAIL] BC1 :: boss_bone_lich x1.35 (bone_lich), 2.89 m, hall: hidden 0 (chest to chest 0 of 18 winds-up), outside 6 (chest to chest 6), the head of the one he is locked on 0, of 162 locked rear weapon_r 0.6 side 0 outside (-0.3, 1.1) at 0.8 m; locked rear weapon_r 0.8 side 0 outside (-0.3, 1.1) at 0.8 m; locked rear weapon_r 1.0 side 0 outside (-0.26, 1.09) at 0.8 m;
--- last lines
  [PASS] BC3 :: before a man: boom, shoulder, turn [4.0, 0.7, 0.3], as before [4.0, 0.7, 0.3]
  [PASS] BC4 :: a wall 2.1 m behind him: the lens 0.24 m before it, arm 4.22 (free 6.00)
  [PASS] BC5 :: he is gone: 1.00, then 0.00, turn 0.00
BIG FOE CAMERA: 53 checks, 1 failed
```

### test_big_foe_camera, run 2: RED (exit 1)
```
[FAIL] BC1 :: boss_bone_lich x1.35 (bone_lich), 2.89 m, hall: hidden 0 (chest to chest 0 of 18 winds-up), outside 6 (chest to chest 6), the head of the one he is locked on 0, of 162 locked rear weapon_r 0.6 side 0 outside (-0.3, 1.1) at 0.8 m; locked rear weapon_r 0.8 side 0 outside (-0.3, 1.1) at 0.8 m; locked rear weapon_r 1.0 side 0 outside (-0.26, 1.09) at 0.8 m;
--- last lines
  [PASS] BC3 :: before a man: boom, shoulder, turn [4.0, 0.7, 0.3], as before [4.0, 0.7, 0.3]
  [PASS] BC4 :: a wall 2.1 m behind him: the lens 0.24 m before it, arm 4.22 (free 6.00)
  [PASS] BC5 :: he is gone: 1.00, then 0.00, turn 0.00
BIG FOE CAMERA: 53 checks, 1 failed
```
