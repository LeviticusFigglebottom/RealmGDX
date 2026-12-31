# Result 1231_232434_weapons-lens2-p8_gt6 (part, 2 to come, by GT6)
- branch: claude/prod-weapons-p8 @ 0ab33d31; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **2 pass, 2 red, 2 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

taken by GT6: suites test_whole_or_gone, test_room_lens, test_tight_camera, test_near_things, test_wall_camera, test_room_lens_places, 23:26 UTC. **What is not named here is free.**

**test_tight_camera on 0ab33d31: 31 of 37, 6 red** (1 on d64432c0, 3 on roomx). One thing in all of them: **his head is drawn with the lens too near to it.** 0.40, 0.42 and 0.46 m in three rows, and 0.50 in two that miss CLEAR_M (0.5 m) by the rounding; the arm is 0.53 to 0.60 m each time and his own view 0.00. It is WG2 of test_whole_or_gone again (31025fda: 0.35 m), here in the 1.5 m shaft, open and indoors. TC2: in the open shaft he comes or goes once under a still camera.
On d64432c0 his own view had begun to take over at such an arm (0.38 at 0.58 m); here it stays at 0.

**test_whole_or_gone on 0ab33d31: 25 of 29, 4 red (6 on 31025fda).** WG4, the leap into the corner, is gone. Left is WG2 alone, the lens too near while he is drawn: small room 12 ticks, 0.49 m at the nearest (73 ticks, 0.35 m before), so nearly there; the upper floor 53 ticks, 0.47 m (60, 0.46 m), looking round in the passage's end. 0.5 m is asked.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_whole_or_gone | 0ab33d31 | **FAIL** rc=4 | 172 | 3.5 | 0 |
| test_tight_camera | 0ab33d31 | **FAIL** rc=6 | 102 | 3.5 | 0 |
| test_near_things | 0ab33d31 | pass | 110 | 3.9 | 0 |
| test_wall_camera | 0ab33d31 | pass | 60 | 3.5 | 0 |

**test_whole_or_gone** @ 0ab33d31 (rc=4, 172 s)
```
  [FAIL] WG2 :: a host without one: 12 ticks, the worst: 0.49 m, into the corner after 0.40 s, own view 0.00, faded 0.00, arm 0.50
  [FAIL] WG2 :: the Flagon's upper floor, a host without one: 53 ticks, the worst: 0.47 m, looks round in the passage's end after 1.52 s, own view 0.00, faded 0.00, arm 0.55
  [FAIL] WG2 :: a host with its own view: 12 ticks, the worst: 0.49 m, into the corner after 0.40 s, own view 0.00, faded 0.00, arm 0.50
  [FAIL] WG2 :: the Flagon's upper floor, a host with its own view: 54 ticks, the worst: 0.46 m, looks round in the passage's end after 1.52 s, own view 0.00, faded 0.00, arm 0.55
WHOLE OR GONE: 29 checks, 4 failed
```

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
