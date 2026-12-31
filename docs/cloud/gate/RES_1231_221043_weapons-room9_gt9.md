# Result 1231_221043_weapons-room9_gt9 (part, 2 to come, by GT9)
- branch: claude/prod-weapons-p8 @ d64432c0; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **1 pass, 1 red, 2 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

**Taken by GT9, 22:12 UTC: test_tight_camera, test_big_foe_camera, test_wall_camera, test_camera_lock_mouse.** What is not named here is free.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_tight_camera | d64432c0 | **FAIL** rc=1 | 99 | 3.5 | 0 |
| test_camera_lock_mouse | d64432c0 | pass | 34 | 3.3 | 0 |

**test_tight_camera** @ d64432c0 (rc=1, 99 s)
```
  [FAIL] TC1 :: 0.9 m shaft, indoors, his face: nearest drawn head 0.38 m (yaw 270 pitch 0.3 arm 0.58 his own view 0.38), not drawn in 2 of 24 looks
TIGHT CAMERA: 37 checks, 1 failed
```
