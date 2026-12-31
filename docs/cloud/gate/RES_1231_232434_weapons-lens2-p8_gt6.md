# Result 1231_232434_weapons-lens2-p8_gt6 (FINAL, complete, by GT6)
- branch: claude/prod-weapons-p8 @ 0ab33d31; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **2 pass, 4 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

taken by GT6: suites test_whole_or_gone, test_room_lens, test_tight_camera, test_near_things, test_wall_camera, test_room_lens_places, 23:26 UTC. **What is not named here is free.**

**test_tight_camera on 0ab33d31: 31 of 37, 6 red** (1 on d64432c0, 3 on roomx). One thing in all of them: **his head is drawn with the lens too near to it.** 0.40, 0.42 and 0.46 m in three rows, and 0.50 in two that miss CLEAR_M (0.5 m) by the rounding; the arm is 0.53 to 0.60 m each time and his own view 0.00. It is WG2 of test_whole_or_gone again (31025fda: 0.35 m), here in the 1.5 m shaft, open and indoors. TC2: in the open shaft he comes or goes once under a still camera.
On d64432c0 his own view had begun to take over at such an arm (0.38 at 0.58 m); here it stays at 0.

**test_whole_or_gone on 0ab33d31: 25 of 29, 4 red (6 on 31025fda).** WG4, the leap into the corner, is gone. Left is WG2 alone, the lens too near while he is drawn: small room 12 ticks, 0.49 m at the nearest (73 ticks, 0.35 m before), so nearly there; the upper floor 53 ticks, 0.47 m (60, 0.46 m), looking round in the passage's end. 0.5 m is asked.

**test_room_lens on 0ab33d31: 22 of 24, 2 red (5 on 31025fda).** RL3 (the leaps of 1.95 and 1.79 m) and RL4 (his back to the wall) are green again. Left is RL2 in the small house, in the middle of the picture in 188 and 199 of 1522 ticks (304 and 333 before; 165 and 193 on roomx), always looking round at the corner by the post.
**test_near_things 7 of 7, test_wall_camera 267 of 267: green.**

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_whole_or_gone | 0ab33d31 | **FAIL** rc=4 | 172 | 3.5 | 0 |
| test_room_lens | 0ab33d31 | **FAIL** rc=2 | 213 | 3.6 | 0 |
| test_tight_camera | 0ab33d31 | **FAIL** rc=6 | 102 | 3.5 | 0 |
| test_near_things | 0ab33d31 | pass | 110 | 3.9 | 0 |
| test_wall_camera | 0ab33d31 | pass | 60 | 3.5 | 0 |
| test_room_lens_places [--fixed-fps 60] | 0ab33d31 | **FAIL** rc=-15 | 295 | 5.3 | 0 |

**test_whole_or_gone** @ 0ab33d31 (rc=4, 172 s)
```
  [FAIL] WG2 :: a host without one: 12 ticks, the worst: 0.49 m, into the corner after 0.40 s, own view 0.00, faded 0.00, arm 0.50
  [FAIL] WG2 :: the Flagon's upper floor, a host without one: 53 ticks, the worst: 0.47 m, looks round in the passage's end after 1.52 s, own view 0.00, faded 0.00, arm 0.55
  [FAIL] WG2 :: a host with its own view: 12 ticks, the worst: 0.49 m, into the corner after 0.40 s, own view 0.00, faded 0.00, arm 0.50
  [FAIL] WG2 :: the Flagon's upper floor, a host with its own view: 54 ticks, the worst: 0.46 m, looks round in the passage's end after 1.52 s, own view 0.00, faded 0.00, arm 0.55
WHOLE OR GONE: 29 checks, 4 failed
```

**test_room_lens** @ 0ab33d31 (rc=2, 213 s)
```
  [FAIL] RL2 :: a small house, a host without one: in the middle of the picture in 188 of 1522 ticks looks round at the corner by the post after 0.60 s arm 2.31 raised 0.00 side 0.73 narrow 0.4; looks round at the corner by the post after 1.60 s arm 0.63 raised 0.00 side 0.58 narrow 0.0; looks round at the end wall after 1.47 s arm 0.68 raised 0.00 side 0.65 narrow 0.0; looks round at the other corner after 2.75 s arm 0.62 raised 1.00 side -0.62 narrow 0.6; looks round at the door again after 2.90 s arm 0.98 raised 0.00 side 0.35 narrow 0.0; 
  [FAIL] RL2 :: a small house, a host with its own view: in the middle of the picture in 199 of 1522 ticks looks round at the corner by the post after 0.65 s arm 2.28 raised 0.00 side 0.89 narrow 0.2; looks round at the corner by the post after 1.32 s arm 1.44 raised 0.00 side 0.91 narrow 0.0; looks round at the end wall after 0.70 s arm 1.83 raised 0.00 side 1.00 narrow 0.0; looks round at the other corner after 1.30 s arm 0.60 raised 0.00 side 0.43 narrow 0.0; looks round at the other corner after 3.90 s arm 0.78 raised 1.00 side -0.20 narrow 0.0; 
ROOM LENS: 24 checks, 2 failed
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

**test_room_lens_places [--fixed-fps 60]** @ 0ab33d31 (rc=-15, 295 s)
```
... last lines:
LENS flagon: 560 ticks, ROOM 96 %, OUT 0 %, between 3.6 %, cut above the hips 0.0 %, 0 changes; nearest wall before the lens 1.21 m, nearer than 0.8 m 0.0 %; in or behind a wall 0 ticks ; people half gone 0 ticks, more than one gone 0
LENS cottage: 1348 ticks, ROOM 88 %, OUT 7 %, between 4.6 %, cut above the hips 0.0 %, 2 changes; nearest wall before the lens 0.03 m, nearer than 0.8 m 1.5 %; in or behind a wall 8 ticks 502 at -0.3/0.0/-0.7 arm 1.91 own 0.0 mix 0.0 R; 668 at -1.8/0.0/-3.6 arm 0.68 own 0.0 mix 0.0 R; 910 at 1.6/1.0/-2.1 arm 2.06 own 0.0 mix 0.0 R; 911 at 1.6/1.0/-2.1 arm 2.02 own 0.0 mix 0.0 R; 912 at 1.6/1.0/-2.1 arm 1.92 own 0.0 mix 0.0 R; 913 at 1.7/1.0/-2.1 arm 1.79 own 0.0 mix 0.0 R; 914 at 1.7/1.0/-2.1 arm 1.64 own 0.0 mix 0.0 R; 1109 at -0.4/2.5/-1.6 arm 3.26 own 0.0 mix 0.0 R; ; people half gone 0 tic
LENS home: 1204 ticks, ROOM 89 %, OUT 0 %, between 11.4 %, cut above the hips 0.0 %, 0 changes; nearest wall before the lens 0.07 m, nearer than 0.8 m 6.9 %; in or behind a wall 28 ticks 266 at -2.7/0.5/1.3 arm 0.91 own 0.0 mix 0.0 R; 267 at -2.7/0.5/1.3 arm 0.94 own 0.0 mix 0.0 R; 312 at -2.7/0.5/1.3 arm 0.80 own 0.0 mix 0.0 R; 347 at -2.7/0.5/1.3 arm 0.82 own 0.0 mix 0.0 R; 348 at -2.7/0.5/1.3 arm 0.82 own 0.0 mix 0.0 R; 349 at -2.7/0.5/1.3 arm 0.83 own 0.0 mix 0.0 R; 351 at -2.7/0.5/1.3 arm 0.93 own 0.0 mix 0.0 R; 352 at -2.7/0.5/1.3 arm 0.94 own 0.0 mix 0.0 R; 354 at -2.7/0.5/1.3 arm 0.95 
LENS flagon: 1017 ticks, ROOM 93 %, OUT 0 %, between 7.0 %, cut above the hips 0.0 %, 0 changes; nearest wall before the lens 0.12 m, nearer than 0.8 m 0.3 %; in or behind a wall 2 ticks 897 at -4.5/0.0/-3.1 arm 0.98 own 0.0 mix 0.0 R; 898 at -4.5/0.0/-3.1 arm 1.00 own 0.0 mix 0.0 R; ; people half gone 0 ticks, more than one gone 0
LENS cottage: 1348 ticks, ROOM 88 %, OUT 7 %, between 4.6 %, cut above the hips 0.0 %, 2 changes; nearest wall before the lens 0.03 m, nearer than 0.8 m 1.5 %; in or behind a wall 8 ticks 502 at -0.3/0.0/-0.7 arm 1.91 own 0.0 mix 0.0 R; 668 at -1.8/0.0/-3.6 arm 0.68 own 0.0 mix 0.0 R; 910 at 1.6/1.0/-2.1 arm 2.06 own 0.0 mix 0.0 R; 911 at 1.6/1.0/-2.1 arm 2.02 own 0.0 mix 0.0 R; 912 at 1.6/1.0/-2.1 arm 1.92 own 0.0 mix 0.0 R; 913 at 1.7/1.0/-2.1 arm 1.79 own 0.0 mix 0.0 R; 914 at 1.7/1.0/-2.1 arm 1.64 own 0.0 mix 0.0 R; 1109 at -0.4/2.5/-1.6 arm 3.26 own 0.0 mix 0.0 R; ; people half gone 0 tic
LENS home: 1204 ticks, ROOM 89 %, OUT 0 %, between 11.4 %, cut above the hips 0.0 %, 0 changes; nearest wall before the lens 0.07 m, nearer than 0.8 m 6.9 %; in or behind a wall 28 ticks 266 at -2.7/0.5/1.3 arm 0.91 own 0.0 mix 0.0 R; 267 at -2.7/0.5/1.3 arm 0.94 own 0.0 mix 0.0 R; 312 at -2.7/0.5/1.3 arm 0.80 own 0.0 mix 0.0 R; 347 at -2.7/0.5/1.3 arm 0.82 own 0.0 mix 0.0 R; 348 at -2.7/0.5/1.3 arm 0.82 own 0.0 mix 0.0 R; 349 at -2.7/0.5/1.3 arm 0.83 own 0.0 mix 0.0 R; 351 at -2.7/0.5/1.3 arm 0.93 own 0.0 mix 0.0 R; 352 at -2.7/0.5/1.3 arm 0.94 own 0.0 mix 0.0 R; 354 at -2.7/0.5/1.3 arm 0.95 
LENS flagon: 1906 ticks, ROOM 96 %, OUT 0 %, between 3.7 %, cut above the hips 0.0 %, 0 changes; nearest wall before the lens 0.12 m, nearer than 0.8 m 0.2 %; in or behind a wall 2 ticks 897 at -4.5/0.0/-3.1 arm 0.98 own 0.0 mix 0.0 R; 898 at -4.5/0.0/-3.1 arm 1.00 own 0.0 mix 0.0 R; ; people half gone 0 ticks, more than one gone 0
delve: 5000 places to stand, far (-114, 0, -10), tight (-114, 0, -10) (1.32), up <null>, down <null>
LENS cottage: 1348 ticks, ROOM 88 %, OUT 7 %, between 4.6 %, cut above the hips 0.0 %, 2 changes; nearest wall before the lens 0.03 m, nearer than 0.8 m 1.5 %; in or behind a wall 8 ticks 502 at -0.3/0.0/-0.7 arm 1.91 own 0.0 mix 0.0 R; 668 at -1.8/0.0/-3.6 arm 0.68 own 0.0 mix 0.0 R; 910 at 1.6/1.0/-2.1 arm 2.06 own 0.0 mix 0.0 R; 911 at 1.6/1.0/-2.1 arm 2.02 own 0.0 mix 0.0 R; 912 at 1.6/1.0/-2.1 arm 1.92 own 0.0 mix 0.0 R; 913 at 1.7/1.0/-2.1 arm 1.79 own 0.0 mix 0.0 R; 914 at 1.7/1.0/-2.1 arm 1.64 own 0.0 mix 0.0 R; 1109 at -0.4/2.5/-1.6 arm 3.26 own 0.0 mix 0.0 R; ; people half gone 0 tic
LENS home: 1204 ticks, ROOM 89 %, OUT 0 %, between 11.4 %, cut above the hips 0.0 %, 0 changes; nearest wall before the lens 0.07 m, nearer than 0.8 m 6.9 %; in or behind a wall 28 ticks 266 at -2.7/0.5/1.3 arm 0.91 own 0.0 mix 0.0 R; 267 at -2.7/0.5/1.3 arm 0.94 own 0.0 mix 0.0 R; 312 at -2.7/0.5/1.3 arm 0.80 own 0.0 mix 0.0 R; 347 at -2.7/0.5/1.3 arm 0.82 own 0.0 mix 0.0 R; 348 at -2.7/0.5/1.3 arm 0.82 own 0.0 mix 0.0 R; 349 at -2.7/0.5/1.3 arm 0.83 own 0.0 mix 0.0 R; 351 at -2.7/0.5/1.3 arm 0.93 own 0.0 mix 0.0 R; 352 at -2.7/0.5/1.3 arm 0.94 own 0.0 mix 0.0 R; 354 at -2.7/0.5/1.3 arm 0.95 
LENS flagon: 1906 ticks, ROOM 96 %, OUT 0 %, between 3.7 %, cut above the hips 0.0 %, 0 changes; nearest wall before the lens 0.12 m, nearer than 0.8 m 0.2 %; in or behind a wall 2 ticks 897 at -4.5/0.0/-3.1 arm 0.98 own 0.0 mix 0.0 R; 898 at -4.5/0.0/-3.1 arm 1.00 own 0.0 mix 0.0 R; ; people half gone 0 ticks, more than one gone 0
LENS delve: 1442 ticks, ROOM 95 %, OUT 0 %, between 5.2 %, cut above the hips 5.5 %, 0 changes; nearest wall before the lens 1.55 m, nearer than 0.8 m 0.0 %; in or behind a wall 7 ticks 1213 at -8220.3/7.6/121.2 arm 0.60 own 0.0 mix 0.0 O; 1214 at -8220.3/7.6/121.2 arm 0.60 own 0.0 mix 0.0 O; 1215 at -8220.3/7.6/121.2 arm 0.60 own 0.0 mix 0.0 O; 1216 at -8220.3/7.6/121.2 arm 0.60 own 0.0 mix 0.0 O; 1217 at -8220.3/7.6/121.2 arm 0.60 own 0.0 mix 0.0 O; 1218 at -8220.3/7.6/121.2 arm 0.60 own 0.0 mix 0.0 O; 1219 at -8220.3/7.5/121.2 arm 0.60 own 0.0 mix 0.0 O; ; people half gone 0 ticks, more tha
```
