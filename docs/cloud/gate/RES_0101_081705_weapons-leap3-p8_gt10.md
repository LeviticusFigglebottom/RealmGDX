# Result 0101_081705_weapons-leap3-p8_gt10 (FINAL, complete, by GT10)
- branch: claude/prod-weapons-leap3 @ 30894c91; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **0 suites green, 1 red at the first run, 0 runs to come** (repeats and base runs are not counted); SCRIPT ERROR lines: 0; leak or orphan lines: 0

**Taken by GT10, 08:17 UTC: probe_leap.** What is not named here is free.
A measurement: the LEAP and SUM lines are the answer, rc is no verdict.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| probe_leap | 30894c91 | **FAIL** rc=6 | 361 | 3.6 | 0 |

**probe_leap** @ 30894c91 (rc=6, 361 s)
```
  [FAIL] SUM a small house, a host without one before 0: eyes 28 of 1503, changes 3 (2 turning), middle 100, wall 0, cut 0, leap 0.37; to the corner by the post after 0.32 s: in the picture; looks round at the end wall after 2.97 s: his eyes; looks round at the end wall after 3.37 s: in the picture; 
  [FAIL] RL1 :: a small house, a host without one: 1503 ticks, his own eyes 2 %, 3 changes (2 while he looks round) to the corner by the post after 0.32 s: in the picture; looks round at the end wall after 2.97 s: his eyes; looks round at the end wall after 3.37 s: in the picture; 
  [FAIL] LEAP 1.37 looks round at the corner by the post after 0.25 s at (-3.91, 0.01, 2.07) yaw 110 :: WALL at 1.18 of 2.50 p (-3.05, 1.63, 1.35) n (0.0, 0.0, 1.0), back 0.00 ((-3.05, 1.64, 1.35)) +0.20:free -0.20:0.00 +0.28:free -0.28:0.07 +0.37:free -0.37:free +0.50:free -0.50:free || got 1.81 then 3.30 was 2.76, line 2.46, post 2.46, eye 2.46, raise 0.00 side 1.00 >> got 3.30 then 3.30 was 2.46, line 2.46, post 2.46, eye 1.09, raise 0.00 side 1.00
  [FAIL] LEAP 0.45 looks round at the corner by the post after 0.37 s at (-3.91, 0.01, 2.07) yaw 119 :: WALL at 1.18 of 2.50 p (-3.05, 1.63, 1.35) n (0.0, 0.0, 1.0), back 0.00 ((-3.05, 1.64, 1.35)) +0.20:free -0.20:0.00 +0.28:free -0.28:0.07 +0.37:free -0.37:free +0.50:free -0.50:free || got 3.30 then 3.30 was 1.32, line 1.32, post 1.34, eye 1.34, raise 0.00 side 1.00 >> got 1.26 then 3.30 was 1.34, line 1.32, post 0.89, eye 0.89, raise 0.00 side 1.00
  [FAIL] LEAP 1.21 looks round at the door again after 1.90 s at (-2.24, 0.01, 1.86) yaw 933 :: WALL at 1.09 of 2.20 p (-3.05, 1.61, 1.15) n (1.0, 0.0, 0.0), back 0.01 ((-3.05, 1.61, 1.15)) +0.20:free -0.20:0.02 +0.28:free -0.28:0.11 +0.37:free -0.37:free +0.50:free -0.50:free || got 1.73 then 2.24 was 2.45, line 2.23, post 2.23, eye 2.23, raise 0.00 side 1.00 >> got 2.44 then 2.22 was 2.23, line 2.23, post 2.23, eye 1.02, raise 0.00 side 1.00
  [FAIL] SUM a small house, a host with its own view before 0: eyes 28 of 1503, changes 3 (2 turning), middle 110, wall 0, cut 0, leap 1.37; to the corner by the post after 0.32 s: in the picture; looks round at the end wall after 2.97 s: his eyes; looks round at the end wall after 3.37 s: in the picture; 
  [FAIL] RL1 :: a small house, a host with its own view: 1503 ticks, his own eyes 2 %, 3 changes (2 while he looks round) to the corner by the post after 0.32 s: in the picture; looks round at the end wall after 2.97 s: his eyes; looks round at the end wall after 3.37 s: in the picture; 
  [FAIL] RL3 :: a small house, a host with its own view: at most 1.37 m in a tick (looks round at the corner by the post after 0.25 s, arm 1.09 of 3.30, raised 0.00, side 1.00, by (-1.1, -0.27, 0.78))
  [FAIL] LEAP 0.46 looks round in the passage after 0.52 s at (-1.44, 8.0, 0.5) yaw 678 :: WALL at 0.78 of 1.08 p (-1.69, 9.53, 1.22) n (0.0, 0.0, -1.0), back 0.20 ((-1.76, 9.57, 1.41)) +0.20:free -0.20:0.03 +0.28:free -0.28:0.00 +0.37:free -0.37:free +0.50:free -0.50:free || got 1.49 then 0.60 was 1.13, line 1.13, post 1.13, eye 1.13, raise 0.00 side 1.00 >> got 0.96 then 0.60 was 1.13, line 0.70, post 0.68, eye 0.68, raise 0.00 side 1.00
  [FAIL] LEAP 0.69 looks round in the passage's end after 1.45 s at (1.29, 8.0, 0.5) yaw 1846 :: WALL at 0.95 of 1.55 p (1.69, 9.58, 1.36) n (-1.0, 0.0, 0.0), back 0.05 ((1.7, 9.59, 1.41)) +0.20:free -0.20:0.02 +0.28:free -0.28:0.06 +0.37:free -0.37:0.09 +0.50:free -0.50:free || got 2.39 then 2.59 was 1.58, line 1.58, post 1.58, eye 1.58, raise 0.00 side -1.00 >> got 2.38 then 2.54 was 1.58, line 1.58, post 1.58, eye 0.89, raise 0.00 side -1.00
  [FAIL] SUM the Flagon's upper floor before 0: eyes 0 of 2427, changes 0 (0 turning), middle 126, wall 0, cut 0, leap 0.69; 
  [FAIL] RL3 :: the Flagon's upper floor: at most 0.69 m in a tick (looks round in the passage's end after 1.45 s, arm 0.89 of 2.38, raised 0.00, side -1.00, by (-0.23, -0.14, -0.64))
  [FAIL] SUM plant 2: eyes 0 of 2427, changes 0 (0 turning), middle 126, leap 0.69; 
  [FAIL] RL7 :: planted: room that counts while he turns is seen, 0 changes upstairs
  [FAIL] SUM plant 1: eyes 28 of 1503, changes 3 (2 turning), middle 100, leap 0.37; to the corner by the post after 0.32 s: in the picture; looks round at the end wall after 2.97 s: his eyes; looks round at the end wall after 3.37 s: in the picture; 
  [FAIL] RL7 :: planted: a lens that hears late of the post is seen to leap, 0.37 m (to the door again after 0.30 s, arm 2.20 of 2.14, raised 0.00, side 1.00, by (0.04, -0.08, 0.36))
  [FAIL] SUM plant 4: eyes 17 of 1528, changes 1 (0 turning), middle 197, leap 0.32; to the corner by the post after 0.32 s: in the picture; 
  [FAIL] LEAP 1.26 looks round in the corner after 14.03 s at (-3.85, 0.0, 2.05) yaw 1192 :: WALL at 1.12 of 2.31 p (-3.05, 1.6, 1.35) n (0.0, 0.0, 1.0), back 0.00 ((-3.05, 1.6, 1.35)) +0.20:free -0.20:0.01 +0.28:free -0.28:0.08 +0.37:free -0.37:free +0.50:free -0.50:free || got 1.74 then 4.00 was 2.54, line 2.29, post 2.29, eye 2.29, raise 0.00 side 1.00 >> got 3.94 then 4.00 was 2.29, line 2.29, post 2.29, eye 1.03, raise 0.00 side 1.00
  [FAIL] SUM plant 0: eyes 0 of 900, changes 0 (0 turning), middle 82, leap 1.26; 
  [FAIL] SUM plant 2: eyes 0 of 900, changes 0 (0 turning), middle 82, leap 1.26; 
  [FAIL] SUM plant 8: eyes 0 of 900, changes 0 (0 turning), middle 100, leap 0.92; 
  [FAIL] SUM a small house before 0: eyes 878 of 1506, changes 9 (8 turning), middle 135, wall 0, cut 9, leap 0.33; looks round at the corner by the post after 0.72 s: in the picture; looks round at the corner by the post after 1.48 s: his eyes; to the end wall after 0.37 s: in the picture; looks round at the end wall after 1.63 s: his eyes; looks round at the end wall after 4.32 s: in the picture; looks round at the other corner after 1.13 s: his eyes; looks round at the other corner after 4.52 s: in the picture; looks round at the door again after 1.62 s: his eyes; looks round at the door again after 4.33 s: in the picture; 
ROOM LENS: 62 checks, 6 failed
```

probe_leap @ 30894c91, lines asked for:
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org
  [FAIL] SUM a small house, a host without one before 0: eyes 28 of 1503, changes 3 (2 turning), middle 100, wall 0, cut 0, leap 0.37; to the corner by the post after 0.32 s: in the picture; looks round at the end wall after 2.97 s: his eyes; looks round at the end wall after 3.37 s: in the picture; 
  [FAIL] RL1 :: a small house, a host without one: 1503 ticks, his own eyes 2 %, 3 changes (2 while he looks round) to the corner by the post after 0.32 s: in the picture; looks round at the end wall after 2.97 s: his eyes; looks round at the end wall after 3.37 s: in the picture; 
  [PASS] RL2 :: a small house, a host without one: cut in 0 ticks 
  [PASS] RL2 :: a small house, a host without one: in the middle of the picture in 100 of 1503 ticks looks round at the corner by the post after 0.55 s arm 2.22 raised 0.00 side 0.68 narrow 0.5; looks round at the end wall after 1.43 s arm 1.40 raised 0.00 side 0.56 narrow 0.0; looks round at the other corner after 3.52 s arm 0.90 raised 1.00 side 0.48 narrow 0.0; 
  [PASS] RL8 :: a small house, a host without one: in or behind a wall in 0 of 1503 ticks 
  [PASS] RL10 :: a small house, a host without one: the picture looks at most 0.0 degrees beside where he looks
  [PASS] RL3 :: a small house, a host without one: at most 0.37 m in a tick (to the door again after 0.30 s, arm 2.20 of 2.14, raised 0.00, side 1.00, by (0.04, -0.08, 0.36))
  [FAIL] LEAP 1.37 looks round at the corner by the post after 0.25 s at (-3.91, 0.01, 2.07) yaw 110 :: WALL at 1.18 of 2.50 p (-3.05, 1.63, 1.35) n (0.0, 0.0, 1.0), back 0.00 ((-3.05, 1.64, 1.35)) +0.20:free -0.20:0.00 +0.28:free -0.28:0.07 +0.37:free -0.37:free +0.50:free -0.50:free || got 1.81 then 3.30 was 2.76, line 2.46, post 2.46, eye 2.46, raise 0.00 side 1.00 >> got 3.30 then 3.30 was 2.46, line 2.46, post 2.46, eye 1.09, raise 0.00 side 1.00
  [FAIL] LEAP 0.45 looks round at the corner by the post after 0.37 s at (-3.91, 0.01, 2.07) yaw 119 :: WALL at 1.18 of 2.50 p (-3.05, 1.63, 1.35) n (0.0, 0.0, 1.0), back 0.00 ((-3.05, 1.64, 1.35)) +0.20:free -0.20:0.00 +0.28:free -0.28:0.07 +0.37:free -0.37:free +0.50:free -0.50:free || got 3.30 then 3.30 was 1.32, line 1.32, post 1.34, eye 1.34, raise 0.00 side 1.00 >> got 1.26 then 3.30 was 1.34, line 1.32, post 0.89, eye 0.89, raise 0.00 side 1.00
  [FAIL] LEAP 1.21 looks round at the door again after 1.90 s at (-2.24, 0.01, 1.86) yaw 933 :: WALL at 1.09 of 2.20 p (-3.05, 1.61, 1.15) n (1.0, 0.0, 0.0), back 0.01 ((-3.05, 1.61, 1.15)) +0.20:free -0.20:0.02 +0.28:free -0.28:0.11 +0.37:free -0.37:free +0.50:free -0.50:free || got 1.73 then 2.24 was 2.45, line 2.23, post 2.23, eye 2.23, raise 0.00 side 1.00 >> got 2.44 then 2.22 was 2.23, line 2.23, post 2.23, eye 1.02, raise 0.00 side 1.00
  [FAIL] SUM a small house, a host with its own view before 0: eyes 28 of 1503, changes 3 (2 turning), middle 110, wall 0, cut 0, leap 1.37; to the corner by the post after 0.32 s: in the picture; looks round at the end wall after 2.97 s: his eyes; looks round at the end wall after 3.37 s: in the picture; 
  [FAIL] RL1 :: a small house, a host with its own view: 1503 ticks, his own eyes 2 %, 3 changes (2 while he looks round) to the corner by the post after 0.32 s: in the picture; looks round at the end wall after 2.97 s: his eyes; looks round at the end wall after 3.37 s: in the picture; 
  [PASS] RL2 :: a small house, a host with its own view: cut in 0 ticks 
  [PASS] RL2 :: a small house, a host with its own view: in the middle of the picture in 110 of 1503 ticks looks round at the corner by the post after 0.50 s arm 0.89 raised 0.00 side 0.84 narrow 0.2; looks round at the corner by the post after 1.40 s arm 1.35 raised 0.00 side -0.37 narrow 0.0; looks round at the other corner after 2.98 s arm 0.87 raised 1.00 side -0.35 narrow 1.0; 
  [PASS] RL8 :: a small house, a host with its own view: in or behind a wall in 0 of 1503 ticks 
  [PASS] RL10 :: a small house, a host with its own view: the picture looks at most 0.0 degrees beside where he looks
  [FAIL] RL3 :: a small house, a host with its own view: at most 1.37 m in a tick (looks round at the corner by the post after 0.25 s, arm 1.09 of 3.30, raised 0.00, side 1.00, by (-1.1, -0.27, 0.78))
  [PASS] RL4 :: his back to the wall: arm 0.92, his own view 0.0, cut 0 
  [PASS] RL4 :: his back to the wall: the lens in or behind it in 0 ticks
  [PASS] RL9 :: the leaf of a door stays where the open is behind it
  [PASS] RL9 :: the leaf of a door on its wall gives way, with a room behind it
  [PASS] RL9 :: a wall as thin does not
  [PASS] RL9 :: nor does it beside its end, as at a doorway
  [PASS] RL5 :: a post 1.1 m behind him: arm 2.67
       in the niche: his own view 1.0, arm 0.36, changes 0
  [PASS] RL6 :: into the niche and out: 1 changes, now 0.0
  [FAIL] LEAP 0.46 looks round in the passage after 0.52 s at (-1.44, 8.0, 0.5) yaw 678 :: WALL at 0.78 of 1.08 p (-1.69, 9.53, 1.22) n (0.0, 0.0, -1.0), back 0.20 ((-1.76, 9.57, 1.41)) +0.20:free -0.20:0.03 +0.28:free -0.28:0.00 +0.37:free -0.37:free +0.50:free -0.50:free || got 1.49 then 0.60 was 1.13, line 1.13, post 1.13, eye 1.13, raise 0.00 side 1.00 >> got 0.96 then 0.60 was 1.13, line 0.70, post 0.68, eye 0.68, raise 0.00 side 1.00
  [FAIL] LEAP 0.69 looks round in the passage's end after 1.45 s at (1.29, 8.0, 0.5) yaw 1846 :: WALL at 0.95 of 1.55 p (1.69, 9.58, 1.36) n (-1.0, 0.0, 0.0), back 0.05 ((1.7, 9.59, 1.41)) +0.20:free -0.20:0.02 +0.28:free -0.28:0.06 +0.37:free -0.37:0.09 +0.50:free -0.50:free || got 2.39 then 2.59 was 1.58, line 1.58, post 1.58, eye 1.58, raise 0.00 side -1.00 >> got 2.38 then 2.54 was 1.58, line 1.58, post 1.58, eye 0.89, raise 0.00 side -1.00
  [FAIL] SUM the Flagon's upper floor before 0: eyes 0 of 2427, changes 0 (0 turning), middle 126, wall 0, cut 0, leap 0.69; 
  [PASS] RL1 :: the Flagon's upper floor: 2427 ticks, his own eyes 0 %, 0 changes (0 while he looks round) 
  [PASS] RL2 :: the Flagon's upper floor: cut in 0 ticks 
  [PASS] RL2 :: the Flagon's upper floor: in the middle of the picture in 126 of 2427 ticks to the passage after 0.60 s arm 2.02 raised 0.00 side 0.62 narrow 0.6; looks round in the passage after 2.57 s arm 0.71 raised 0.00 side -0.05 narrow 0.0; to Marta's room after 0.02 s arm 1.03 raised 0.00 side 0.35 narrow 1.0; to the merchant's room after 0.73 s arm 1.70 raised 0.00 side -0.35 narrow 1.0; 
  [PASS] RL8 :: the Flagon's upper floor: in or behind a wall in 0 of 2427 ticks 
  [PASS] RL10 :: the Flagon's upper floor: the picture looks at most 0.0 degrees beside where he looks
  [FAIL] RL3 :: the Flagon's upper floor: at most 0.69 m in a tick (looks round in the passage's end after 1.45 s, arm 0.89 of 2.38, raised 0.00, side -1.00, by (-0.23, -0.14, -0.64))
  [FAIL] SUM plant 2: eyes 0 of 2427, changes 0 (0 turning), middle 126, leap 0.69; 
  [FAIL] RL7 :: planted: room that counts while he turns is seen, 0 changes upstairs
  [FAIL] SUM plant 1: eyes 28 of 1503, changes 3 (2 turning), middle 100, leap 0.37; to the corner by the post after 0.32 s: in the picture; looks round at the end wall after 2.97 s: his eyes; looks round at the end wall after 3.37 s: in the picture; 
  [FAIL] RL7 :: planted: a lens that hears late of the post is seen to leap, 0.37 m (to the door again after 0.30 s, arm 2.20 of 2.14, raised 0.00, side 1.00, by (0.04, -0.08, 0.36))
  [FAIL] SUM plant 4: eyes 17 of 1528, changes 1 (0 turning), middle 197, leap 0.32; to the corner by the post after 0.32 s: in the picture; 
  [PASS] RL7 :: planted: slow from shoulder to shoulder he is seen in the middle, 197 of 1528 ticks
  [FAIL] LEAP 1.26 looks round in the corner after 14.03 s at (-3.85, 0.0, 2.05) yaw 1192 :: WALL at 1.12 of 2.31 p (-3.05, 1.6, 1.35) n (0.0, 0.0, 1.0), back 0.00 ((-3.05, 1.6, 1.35)) +0.20:free -0.20:0.01 +0.28:free -0.28:0.08 +0.37:free -0.37:free +0.50:free -0.50:free || got 1.74 then 4.00 was 2.54, line 2.29, post 2.29, eye 2.29, raise 0.00 side 1.00 >> got 3.94 then 4.00 was 2.29, line 2.29, post 2.29, eye 1.03, raise 0.00 side 1.00
       CORNER way 0: his eyes 0 of 900, 0 changes 
  [FAIL] SUM plant 0: eyes 0 of 900, changes 0 (0 turning), middle 82, leap 1.26; 
       CORNER way 2: his eyes 0 of 900, 0 changes 
  [FAIL] SUM plant 2: eyes 0 of 900, changes 0 (0 turning), middle 82, leap 1.26; 
       CORNER way 8: his eyes 0 of 900, 0 changes 
  [FAIL] SUM plant 8: eyes 0 of 900, changes 0 (0 turning), middle 100, leap 0.92; 
  [FAIL] SUM a small house before 0: eyes 878 of 1506, changes 9 (8 turning), middle 135, wall 0, cut 9, leap 0.33; looks round at the corner by the post after 0.72 s: in the picture; looks round at the corner by the post after 1.48 s: his eyes; to the end wall after 0.37 s: in the picture; looks round at the end wall after 1.63 s: his eyes; looks round at the end wall after 4.32 s: in the picture; looks round at the other corner after 1.13 s: his eyes; looks round at the other corner after 4.52 s: in the picture; looks round at the door again after 1.62 s: his eyes; looks round at the door again after 4.33 s: in the picture; 
       planted: a small house: 1506 ticks, his own eyes 58 %, 9 changes (8 while he looks round) looks round at the corner by the post after 0.72 s: in the picture; looks round at the corner by the post after 1.48 s: his eyes; to the end wall after 0.37 s: in the picture; looks round at the end wall after 1.63 s: his eyes; looks round at the end wall after 4.32 s: in the picture; looks round at the other corner after 1.13 s: his eyes; looks round at the other corner after 4.52 s: in the picture; looks round at the door again after 1.62 s: his eyes; looks round at the door again after 4.33 s: in the picture;  cut 9
  [PASS] RL10 :: the lens turns his own yaw
  [PASS] RL10 :: the lens turns his own yaw
  [PASS] RL10 :: the lens turns his own yaw
  [PASS] RL10 :: the lens turns his own yaw
  [PASS] RL10 :: the lens turns his own yaw
  [PASS] RL10 :: the lens turns his own yaw
  [PASS] RL10 :: the lens turns his own yaw
  [PASS] RL10 :: the lens turns his own yaw
  [PASS] RL10 :: the lens turns his own yaw
  [PASS] RL10 :: the lens turns his own yaw
  [PASS] RL10 :: the lens turns his own yaw
  [PASS] RL10 :: the lens turns his own yaw
  [PASS] RL10 :: the lens turns his own yaw
  [PASS] RL10 :: the lens turns his own yaw
  [PASS] RL10 :: the lens turns his own yaw
  [PASS] RL10 :: the lens turns his own yaw
  [PASS] RL10 :: the lens turns his own yaw
  [PASS] RL10 :: the lens turns his own yaw
  [PASS] RL10 :: the lens turns his own yaw
  [PASS] RL10 :: the lens turns his own yaw
  [PASS] RL10 :: the lens turns his own yaw
  [PASS] RL10 :: the lens turns his own yaw
  [PASS] RL10 :: the lens turns his own yaw
  [PASS] RL10 :: the lens turns his own yaw
  [PASS] RL10 :: the lens turns his own yaw
  [PASS] RL10 :: the lens turns his own yaw
  [PASS] RL10 :: the lens turns his own yaw
  [PASS] RL10 :: the lens turns his own yaw
  [PASS] RL10 :: the lens turns his own yaw
  [PASS] RL10 :: the lens turns his own yaw
  [PASS] RL10 :: planted: a picture turned 34 degrees is seen (34.4)
  [PASS] RL8 :: planted: a lens that goes into the wall behind him is seen in 443 ticks
  [PASS] RL7 :: planted: the lens of before is seen to change or to cut him
ROOM LENS: 62 checks, 6 failed
```
