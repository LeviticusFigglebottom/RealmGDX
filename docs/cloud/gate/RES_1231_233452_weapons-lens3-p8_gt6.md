# Result 1231_233452_weapons-lens3-p8_gt6 (FINAL, complete, by GT6)
- branch: claude/prod-weapons-p8 @ 0a094f28; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **3 pass, 2 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 1

taken by GT6: suites test_room_lens_places, test_whole_or_gone, test_room_lens, test_tight_camera, test_wall_camera, 23:36 UTC. **What is not named here is free.**

**test_room_lens_places on 0a094f28: 16 of 20, 4 red, and all of them small.**
- RP1 (cut above the hips) is green in all four places for the first time: 0 ticks in the cottage, the home and the Flagon, 5 of 2642 in the delve. RP3 (walls) and RP5 green.
- RP4, in or behind a wall: 3, 5 and 1 single ticks in cottage, home and Flagon (16, 42 and 0 on 31025fda, where the delve had 23; it has none now).
- RP2, home: 6 changes for 5.
**What no row judges: his own eyes have come back.** Share of the walk in first person: home 42 % (22 % on 31025fda), cottage 19 % (7 %), the Flagon 9 % (0 %), delve 6 % (1 %, on a longer walk). That is the price of "not drawn with it a hand from his body". In a house a player would be in his own eyes for nearly half of the time; if that is not wanted, a row for the share is.

**test_whole_or_gone 29 of 29, test_tight_camera 37 of 37 (6 red on 0ab33d31) and test_wall_camera 267 of 267: green**, the first of them for the first time on this branch.
**test_room_lens on 0a094f28: 4 red (2 on 0ab33d31), all one thing: his own eyes.** RL1, the small house: 35 % of the walk in first person and 7 changes (0 % and 0 changes up to e33b01d5), four of them while he stands and looks round at the corner by the post; RL4: with his back to the wall he is in his own eyes (1.0), where the row wants him in the picture. The upper floor has 4 changes (RL1), one of them while he looks round. RL2, the middle of the picture, is green now.
So the two rules pull against each other again: "never drawn with the lens nearer than 0.5 m" (WG2, green) and "in the picture with his back to the wall, no changes while he looks round" (RL1, RL4). The share of first person in the real rooms is in the note above.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_room_lens_places [--fixed-fps 60] | 0a094f28 | **FAIL** rc=4 | 381 | 5.3 | 0 |
| test_whole_or_gone | 0a094f28 | pass | 172 | 3.6 | 0 |
| test_room_lens | 0a094f28 | **FAIL** rc=4 | 213 | 3.6 | 0 |
| test_tight_camera | 0a094f28 | pass | 104 | 3.5 | 0 |
| test_wall_camera | 0a094f28 | pass | 56 | 3.6 | 0 |

**test_room_lens_places [--fixed-fps 60]** @ 0a094f28 (rc=4, 381 s)
```
  [FAIL] RP4 :: cottage: in or behind a wall in 3 ticks 494 at -0.3/0.0/-0.2 arm 1.41 own 0.0 mix 0.0 R; 664 at -1.8/0.0/-3.6 arm 1.56 own 0.0 mix 0.0 R; 672 at -1.8/0.0/-3.6 arm 0.58 own 0.0 mix 0.0 R;  430 out at 4.4/0.0/-0.6 yaw 112 R arm 0.54 of 0.94 hips 0.00/0.00 own 1.0 mix 0.0, pitch -0.15 of -0.15, fov 62 of +18, belt 0.97 of 0.97 up, lens 1.51 up, 0.18 off | 694 out at -1.8/0.0/-3.6 yaw 526 R arm 0.23 of 0.24 hips 0.00/0.00 own 1.0 mix 0.0, pitch -0.15 of -0.15, fov 62 of +17, belt 0.96 of 0.97 up, lens 1.51 up, 0.20 off
  [FAIL] RP2 :: home: 6 changes, his own eyes 42 % 94 out at -0.2/0.0/1.9 yaw 158 R arm 0.64 of 1.00 hips 0.00/0.00 own 1.0 mix 0.0, pitch -0.15 of -0.15, fov 62 of +18, belt 0.96 of 0.96 up, lens 1.49 up, 0.19 off | 277 out at -2.7/0.5/1.4 yaw 154 R arm 0.66 of 1.94 hips 0.00/0.00 own 1.0 mix 0.0, pitch -0.15 of -0.15, fov 62 of +17, belt 0.96 of 0.96 up, lens 1.51 up, 0.18 off | 508 out at -1.7/0.1/-0.1 yaw 919 R arm 0.28 of 0.38 hips 0.00/0.00 own 1.0 mix 0.0, pitch -0.15 of -0.15, fov 62 of +18, belt 0.94 of 0.95 up, lens 1.49 up, 0.17 off
  [FAIL] RP4 :: home: in or behind a wall in 5 ticks 411 at -0.4/0.0/-0.1 arm 0.81 own 0.0 mix 0.0 R; 473 at -1.7/0.1/-0.1 arm 0.79 own 0.0 mix 0.0 R; 860 at -2.3/2.2/-0.9 arm 1.43 own 0.0 mix 0.0 R; 862 at -2.3/2.2/-0.9 arm 1.45 own 0.0 mix 0.0 R; 863 at -2.3/2.2/-0.9 arm 1.42 own 0.0 mix 0.0 R;  94 out at -0.2/0.0/1.9 yaw 158 R arm 0.64 of 1.00 hips 0.00/0.00 own 1.0 mix 0.0, pitch -0.15 of -0.15, fov 62 of +18, belt 0.96 of 0.96 up, lens 1.49 up, 0.19 off | 277 out at -2.7/0.5/1.4 yaw 154 R arm 0.66 of 1.94 hips 0.00/0.00 own 1.0 mix 0.0, pitch -0.15 of -0.15, fov 62 of +17, belt 0.96 of 0.
  [FAIL] RP4 :: flagon: in or behind a wall in 1 ticks 346 at 4.2/0.0/-4.9 arm 1.44 own 0.0 mix 0.0 R;  936 out at -4.5/0.0/-3.1 yaw 611 R arm 0.45 of 1.13 hips 0.00/0.00 own 1.0 mix 0.0, pitch -0.15 of -0.15, fov 62 of +17, belt 0.95 of 0.96 up, lens 1.50 up, 0.17 off | 1947 out at 3.0/3.7/0.3 yaw 821 R arm 0.65 of 0.71 hips 0.00/0.00 own 1.0 mix 0.0, pitch -0.15 of -0.15, fov 62 of +18, belt 0.94 of 0.95 up, lens 1.49 up, 0.15 off
```

**test_room_lens** @ 0a094f28 (rc=4, 213 s)
```
  [FAIL] RL1 :: a small house, a host without one: 1494 ticks, his own eyes 35 %, 7 changes (4 while he looks round) looks round at the corner by the post after 0.00 s: in the picture; looks round at the corner by the post after 2.85 s: his eyes; to the long wall after 0.68 s: in the picture; looks round at the end wall after 2.95 s: his eyes; to the chimney after 0.50 s: in the picture; looks round at the other corner after 2.38 s: his eyes; to the door again after 0.55 s: in the picture; 
  [FAIL] RL1 :: a small house, a host with its own view: 1494 ticks, his own eyes 35 %, 7 changes (4 while he looks round) looks round at the corner by the post after 0.00 s: in the picture; looks round at the corner by the post after 2.85 s: his eyes; to the long wall after 0.68 s: in the picture; looks round at the end wall after 2.95 s: his eyes; to the chimney after 0.50 s: in the picture; looks round at the other corner after 2.38 s: his eyes; to the door again after 0.55 s: in the picture; 
  [FAIL] RL4 :: his back to the wall: arm 0.77, his own view 1.0, cut 0 
  [FAIL] RL1 :: the Flagon's upper floor: 2428 ticks, his own eyes 9 %, 4 changes (1 while he looks round) looks round in the passage's end after 1.92 s: his eyes; to Marta's room after 0.23 s: in the picture; to the merchant's room after 0.08 s: his eyes; to the merchant's room after 0.25 s: in the picture; 
ROOM LENS: 24 checks, 4 failed
```
