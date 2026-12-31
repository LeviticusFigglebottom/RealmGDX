# Result 1231_232434_weapons-lens2-p8_gt6 (part, 5 to come, by GT6)
- branch: claude/prod-weapons-p8 @ 0ab33d31; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **0 pass, 1 red, 5 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

taken by GT6: suites test_whole_or_gone, test_room_lens, test_tight_camera, test_near_things, test_wall_camera, test_room_lens_places, 23:26 UTC. **What is not named here is free.**

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_tight_camera | 0ab33d31 | **FAIL** rc=6 | 102 | 3.5 | 0 |

**test_tight_camera** @ 0ab33d31 (rc=6, 102 s)
```
  [FAIL] TC1 :: 0.9 m shaft, indoors, his face: nearest drawn head 0.42 m (yaw 0 pitch -0.9 arm 0.54 his own view 0.00), not drawn in 24 of 24 looks
  [FAIL] TC1 :: 1.5 m shaft, open, his back: nearest drawn head 0.40 m (yaw 0 pitch -0.3 arm 0.54 his own view 0.00), not drawn in 11 of 24 looks
  [FAIL] TC2 :: 1.5 m shaft, open, his back: he came or went 1 times under a still camera
  [FAIL] TC1 :: 1.5 m shaft, open, his face: nearest drawn head 0.46 m (yaw 45 pitch 0.3 arm 0.53 his own view 0.00), not drawn in 0 of 24 looks
  [FAIL] TC1 :: 1.5 m shaft, indoors, his back: nearest drawn head 0.50 m (yaw 0 pitch -0.3 arm 0.60 his own view 0.00), not drawn in 0 of 24 looks
  [FAIL] TC1 :: 1.5 m shaft, indoors, his face: nearest drawn head 0.50 m (yaw 0 pitch 0.3 arm 0.59 his own view 0.00), not drawn in 0 of 24 looks
TIGHT CAMERA: 37 checks, 6 failed
```
