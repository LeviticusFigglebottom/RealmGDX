# Result 1231_230716_weapons-lens-p8_gt6 (FINAL, complete, by GT6)
- branch: claude/prod-weapons-p8 @ 31025fda; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **0 pass, 4 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 1

taken by GT6: suites test_tall_foe_in_hall, test_room_lens, test_whole_or_gone, test_room_lens_places, 23:09 UTC. **What is not named here is free.**

**test_tall_foe_in_hall on 31025fda: 5 of 7 (3 of 7 on b9f840b9).** TF1 is green in both hosts: 0 of 24 pictures not whole, the corner too. Red is TF2 alone, 30 and 43 of 1238 ticks (99 and 101 before), 0.17 and 0.22 s on end at most. What is left is another thing than before, no longer the soles by a hair: "he is not in it" (0.55), for a moment.

**test_whole_or_gone on 31025fda: 23 of 29, 6 red; two on the commit before (1231_224248_weapons-roomx).** WG5 (the corner), WG7 (hips cut) and WG8 (walls in the picture) are green. What came with this commit is the other side of it, **the lens now stands too near to him while he is drawn:**
- WG2: 73 ticks in the small room, 0.35 m at the nearest (into the corner), 60 and 61 ticks on the upper floor, 0.46 m (the passage's end); 0.5 m is asked. It was one tick at 0.50 m before.
- WG4: one tick with a leap of 0.48 and 0.47 m on the way into the corner (0.45 allowed).
So "never into a wall or past one" is paid for with nearness; the arm at those moments is 0.40 to 0.54 m, where fading him out or his own eyes would have been the older answer.

**test_room_lens on 31025fda: 19 of 24, 5 red (2 on roomx).** All five in the small house, the upper floor is green:
- RL3, new: the lens leaps 1.95 and 1.79 m in one tick, looking round at the corner by the post after 0.27 s; most likely the change to "the other shoulder" or "over him" done in one step (the commit's own words; not traced). 0.33 m was the most on e33b01d5.
- RL2: in the middle of the picture in 304 and 333 of 1522 ticks (165 and 193 before).
- RL4, new: with his back to the wall he is cut in 10 ticks, by a hair (hips -1.02, arm 0.36).

**test_room_lens_places on 31025fda: 16 of 20, 4 red; the best the real rooms have had.**
- RP1, cut above the hips, was the open fault since the first run: cottage 0 of 1311 ticks (162 of 1310 on roomx), home 0 of 1182 (252 of 1018), delve 5 of 16582 (200 of 9497); the Flagon 11 of 1911 (243 of 1765), 0.58 % where 0.5 % is allowed. RP2 and RP3 are green in all four places.
- Red is a row new here, RP4 "in or behind a wall": cottage 16 ticks, home 42, delve 23, none in the Flagon. The cottage's stand at 4.4/0.0/-0.6 with the arm at 2.06 m, the home's at -2.7/0.5/1.3.
- RP5 (guests at the lens) saw nobody in three places and one person in the Flagon ("people by"): green, but hardly tried.
**So what a player sees in the houses is much better than test_room_lens and test_tight_camera of the same commit let one think; those are the narrow test rooms and the shaft.**
```
LENS cottage: 475 ticks, ROOM 96 %, OUT 0 %, between 4.0 %, cut above the hips 0.0 %, 0 changes; nearest wall before the lens 0.13 m, nearer than 0.8 m 2.3 %; in or behind a wall 2 ticks 332 at 4.4/0.0/-0.6 arm 2.06 own 0.0 mix 0.0 R; 333 at 4.4/0.0/-0.6 arm 2.06 own 0.0 mix 0.0 R; ; people half gone 0 ticks, more than one gone 0
LENS cottage: 798 ticks, ROOM 82 %, OUT 12 %, between 6.3 %, cut above the hips 0.0 %, 1 changes; nearest wall before the lens 0.11 m, nearer than 0.8 m 3.9 %; in or behind a wall 15 ticks 332 at 4.4/0.0/-0.6 arm 2.06 own 0.0 mix 0.0 R; 333 at 4.4/0.0/-0.6 arm 2.06 own 0.0 mix 0.0 R; 480 at -0.0/0.0/0.0 arm 2.31 own 0.0 mix 0.0 R; 502 at -0.3/0.0/-0.7 arm 2.08 own 0.0 mix 0.0 R; 503 at -0.3/0.0/-0.7 arm 1.89 own 0.0 mix 0.0 R; 648 at -1.8/0.0/-3.6 arm 1.89 own 0.0 mix 0.0 R; 666 at -1.8/0.0/-3.6 arm 1.45 own 0.0 mix 0.0 R; 667 at -1.8/0.0/-3.6 arm 1.37 own 0.0 mix 0.0 R; 668 at -1.8/0.0/-3.6 arm 1.31 own 0.0 mix 0.0 R; ; people half gone 0 ticks, more than one gone 0
LENS cottage: 1311 ticks, ROOM 89 %, OUT 7 %, between 3.8 %, cut above the hips 0.0 %, 2 changes; nearest wall before the lens 0.11 m, nearer than 0.8 m 2.4 %; in or behind a wall 16 ticks 332 at 4.4/0.0/-0.6 arm 2.06 own 0.0 mix 0.0 R; 333 at 4.4/0.0/-0.6 arm 2.06 own 0.0 mix 0.0 R; 480 at -0.0/0.0/0.0 arm 2.31 own 0.0 mix 0.0 R; 502 at -0.3/0.0/-0.7 arm 2.08 own 0.0 mix 0.0 R; 503 at -0.3/0.0/-0.7 arm 1.89 own 0.0 mix 0.0 R; 648 at -1.8/0.0/-3.6 arm 1.89 own 0.0 mix 0.0 R; 666 at -1.8/0.0/-3.6 arm 1.45 own 0.0 mix 0.0 R; 667 at -1.8/0.0/-3.6 arm 1.37 own 0.0 mix 0.0 R; 668 at -1.8/0.0/-3.6 arm 1.31 own 0.0 mix 0.0 R; ; people half gone 0 ticks, more than one gone 0
LENS home: 392 ticks, ROOM 94 %, OUT 0 %, between 5.6 %, cut above the hips 0.0 %, 0 changes; nearest wall before the lens 0.14 m, nearer than 0.8 m 11.0 %; in or behind a wall 36 ticks 264 at -2.7/0.5/1.3 arm 0.98 own 0.0 mix 0.0 R; 265 at -2.7/0.5/1.3 arm 1.00 own 0.0 mix 0.0 R; 266 at -2.7/0.5/1.3 arm 1.01 own 0.0 mix 0.0 R; 267 at -2.7/0.5/1.3 arm 1.06 own 0.0 mix 0.0 R; 268 at -2.7/0.5/1.3 arm 1.10 own 0.0 mix 0.0 R; 310 at -2.7/0.5/1.3 arm 1.21 own 0.0 mix 0.0 R; 311 at -2.7/0.5/1.3 arm 1.21 own 0.0 mix 0.0 R; 312 at -2.7/0.5/1.3 arm 1.21 own 0.0 mix 0.0 R; 313 at -2.7/0.5/1.3 arm 1.07 own 0.0 mix 0.0 R; ; people half gone 0 ticks, more than one gone 0
LENS home: 637 ticks, ROOM 70 %, OUT 22 %, between 7.5 %, cut above the hips 0.0 %, 1 changes; nearest wall before the lens 0.14 m, nearer than 0.8 m 6.8 %; in or behind a wall 36 ticks 264 at -2.7/0.5/1.3 arm 0.98 own 0.0 mix 0.0 R; 265 at -2.7/0.5/1.3 arm 1.00 own 0.0 mix 0.0 R; 266 at -2.7/0.5/1.3 arm 1.01 own 0.0 mix 0.0 R; 267 at -2.7/0.5/1.3 arm 1.06 own 0.0 mix 0.0 R; 268 at -2.7/0.5/1.3 arm 1.10 own 0.0 mix 0.0 R; 310 at -2.7/0.5/1.3 arm 1.21 own 0.0 mix 0.0 R; 311 at -2.7/0.5/1.3 arm 1.21 own 0.0 mix 0.0 R; 312 at -2.7/0.5/1.3 arm 1.21 own 0.0 mix 0.0 R; 313 at -2.7/0.5/1.3 arm 1.07 own 0.0 mix 0.0 R; ; people half gone 0 ticks, more than one gone 0
LENS home: 1182 ticks, ROOM 73 %, OUT 22 %, between 5.2 %, cut above the hips 0.0 %, 2 changes; nearest wall before the lens 0.14 m, nearer than 0.8 m 4.5 %; in or behind a wall 42 ticks 264 at -2.7/0.5/1.3 arm 0.98 own 0.0 mix 0.0 R; 265 at -2.7/0.5/1.3 arm 1.00 own 0.0 mix 0.0 R; 266 at -2.7/0.5/1.3 arm 1.01 own 0.0 mix 0.0 R; 267 at -2.7/0.5/1.3 arm 1.06 own 0.0 mix 0.0 R; 268 at -2.7/0.5/1.3 arm 1.10 own 0.0 mix 0.0 R; 310 at -2.7/0.5/1.3 arm 1.21 own 0.0 mix 0.0 R; 311 at -2.7/0.5/1.3 arm 1.21 own 0.0 mix 0.0 R; 312 at -2.7/0.5/1.3 arm 1.21 own 0.0 mix 0.0 R; 313 at -2.7/0.5/1.3 arm 1.07 own 0.0 mix 0.0 R; ; people half gone 0 ticks, more than one gone 0
LENS flagon: 572 ticks, ROOM 100 %, OUT 0 %, between 0.0 %, cut above the hips 0.0 %, 0 changes; nearest wall before the lens 1.42 m, nearer than 0.8 m 0.0 %; in or behind a wall 0 ticks ; people half gone 0 ticks, more than one gone 0
LENS flagon: 1006 ticks, ROOM 100 %, OUT 0 %, between 0.0 %, cut above the hips 1.1 %, 0 changes; nearest wall before the lens 0.21 m, nearer than 0.8 m 0.1 %; in or behind a wall 0 ticks ; people half gone 0 ticks, more than one gone 0
LENS flagon: 1911 ticks, ROOM 100 %, OUT 0 %, between 0.0 %, cut above the hips 0.6 %, 0 changes; nearest wall before the lens 0.21 m, nearer than 0.8 m 0.1 %; in or behind a wall 0 ticks ; people half gone 0 ticks, more than one gone 0
delve: 5000 places to stand, far (-114, 0, -10), tight (-114, 0, -10) (1.32), up <null>, down <null>
LENS delve: 1258 ticks, ROOM 80 %, OUT 17 %, between 3.3 %, cut above the hips 0.2 %, 1 changes; nearest wall before the lens 1.69 m, nearer than 0.8 m 0.0 %; in or behind a wall 0 ticks ; people half gone 0 ticks, more than one gone 0
LENS delve: 16582 ticks, ROOM 97 %, OUT 1 %, between 1.4 %, cut above the hips 0.0 %, 2 changes; nearest wall before the lens 0.10 m, nearer than 0.8 m 0.1 %; in or behind a wall 23 ticks 1423 at -8220.3/7.6/121.2 arm 0.50 own 0.0 mix 0.0 O; 1424 at -8220.3/7.6/121.2 arm 0.50 own 0.0 mix 0.0 O; 1425 at -8220.3/7.6/121.2 arm 0.50 own 0.0 mix 0.0 O; 1426 at -8220.3/7.6/121.2 arm 0.50 own 0.0 mix 0.0 O; 1427 at -8220.3/7.6/121.2 arm 0.50 own 0.0 mix 0.0 O; 1428 at -8220.3/7.6/121.2 arm 0.50 own 0.0 mix 0.0 O; 1429 at -8220.3/7.5/121.2 arm 0.50 own 0.0 mix 0.0 O; 16491 at -8218.9/7.6/120.9 arm 0.98 own 0.0 mix 0.0 R; ; people half gone 0 ticks, more than one gone 0
  [FAIL] RP4 :: cottage: in or behind a wall in 16 ticks 332 at 4.4/0.0/-0.6 arm 2.06 own 0.0 mix 0.0 R; 333 at 4.4/0.0/-0.6 arm 2.06 own 0.0 mix 0.0 R; 480 at -0.0/0.0/0.0 arm 2.31 own 0.0 mix 0.0 R; 502 at -0.3/0.0/-0.7 arm 2.08 own 0.0 mix 0.0 R; 503 at -0.3/0.0/-0.7 arm 1.89 own 0.0 mix 0.0 R; 648 at -1.8/0.0/-3.6 arm 1.89 own 0.0 mix 0.0 R; 666 at -1.8/0.0/-3.6 arm 1.45 own 0.0 mix 0.0 R; 667 at -1.8/0.0/-3.6 arm 1.37 own 0.0 mix 0.0 R; 668 at -1.8/0.0/-3.6 arm 1.31 own 0.0 mix 0.0 R;  706 out at -1.8/0.0/-3.6 yaw 561 R arm 0.51 of 4.00 hips 0.00/0.00 own 1.0 mix 0.0, pitch -0.15 of -0.15, fov 62 of +14, belt 0.97 of 0.97 up, lens 1.51 up, 0.18 off
  [FAIL] RP4 :: home: in or behind a wall in 42 ticks 264 at -2.7/0.5/1.3 arm 0.98 own 0.0 mix 0.0 R; 265 at -2.7/0.5/1.3 arm 1.00 own 0.0 mix 0.0 R; 266 at -2.7/0.5/1.3 arm 1.01 own 0.0 mix 0.0 R; 267 at -2.7/0.5/1.3 arm 1.06 own 0.0 mix 0.0 R; 268 at -2.7/0.5/1.3 arm 1.10 own 0.0 mix 0.0 R; 310 at -2.7/0.5/1.3 arm 1.21 own 0.0 mix 0.0 R; 311 at -2.7/0.5/1.3 arm 1.21 own 0.0 mix 0.0 R; 312 at -2.7/0.5/1.3 arm 1.21 own 0.0 mix 0.0 R; 313 at -2.7/0.5/1.3 arm 1.07 own 0.0 mix 0.0 R;  497 out at -1.7/0.1/-0.1 yaw 915 R arm 0.25 of 0.41 hips 0.00/0.00 own 1.0 mix 0.0, pitch -0.15 of -0.15, fov 62 of +18, belt 0.94 of 0.95 up, lens 1.49 up, 0.17 off
  [FAIL] RP1 :: flagon: cut above the hips in 11 of 1911 ticks 872 cut at -4.5/0.0/-3.1 yaw 236 R arm 0.37 of 0.45 hips 0.01/-1.04 own 0.0 mix 0.0, pitch -0.81 of -0.15, fov 64 of +12, belt 0.96 of 0.96 up, lens 1.69 up, 0.62 off
  [FAIL] RP4 :: delve: in or behind a wall in 23 ticks 1423 at -8220.3/7.6/121.2 arm 0.50 own 0.0 mix 0.0 O; 1424 at -8220.3/7.6/121.2 arm 0.50 own 0.0 mix 0.0 O; 1425 at -8220.3/7.6/121.2 arm 0.50 own 0.0 mix 0.0 O; 1426 at -8220.3/7.6/121.2 arm 0.50 own 0.0 mix 0.0 O; 1427 at -8220.3/7.6/121.2 arm 0.50 own 0.0 mix 0.0 O; 1428 at -8220.3/7.6/121.2 arm 0.50 own 0.0 mix 0.0 O; 1429 at -8220.3/7.5/121.2 arm 0.50 own 0.0 mix 0.0 O; 16491 at -8218.9/7.6/120.9 arm 0.98 own 0.0 mix 0.0 R;  1038 out at -33.5/0.0/-3.3 yaw 85 O arm 0.30 of 1.74 hips 0.00/0.00 own 1.0 mix 0.0, pitch -0.15 of -0.15, fov 52 of +3, belt 0.88 of 0.89 up, lens 1.42 up, 0.20 off
```

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_tall_foe_in_hall | 31025fda | **FAIL** rc=2 | 40 | 3.6 | 0 |
| test_room_lens | 31025fda | **FAIL** rc=5 | 211 | 3.6 | 0 |
| test_whole_or_gone | 31025fda | **FAIL** rc=6 | 170 | 3.5 | 0 |
| test_room_lens_places [--fixed-fps 60] | 31025fda | **FAIL** rc=4 | 563 | 5.3 | 0 |

**test_tall_foe_in_hall** @ 31025fda (rc=2, 40 s)
```
  [FAIL] TF2 :: a host without one: 30 of 1238 ticks, at most 0.17 s on end ({ "soles": (0.12, -1.07), "he is not in it": (0.0, 0.55) })
  [FAIL] TF2 :: a host with its own view: 43 of 1238 ticks, at most 0.22 s on end ({ "he is not in it": (0.0, 0.55) })
TALL FOE IN HALL: 7 checks, 2 failed
```

**test_room_lens** @ 31025fda (rc=5, 211 s)
```
  [FAIL] RL2 :: a small house, a host without one: in the middle of the picture in 304 of 1522 ticks
  [FAIL] RL3 :: a small house, a host without one: at most 1.95 m in a tick (looks round at the corner by the post after 0.27 s)
  [FAIL] RL2 :: a small house, a host with its own view: in the middle of the picture in 333 of 1522 ticks
  [FAIL] RL3 :: a small house, a host with its own view: at most 1.79 m in a tick (looks round at the corner by the post after 0.28 s)
  [FAIL] RL4 :: his back to the wall: arm 0.74, his own view 0.0, cut 10 his back to the wall (hips -1.02, crown -0.15, arm 0.36)
ROOM LENS: 24 checks, 5 failed
```

**test_whole_or_gone** @ 31025fda (rc=6, 170 s)
```
  [FAIL] WG2 :: a host without one: 73 ticks, the worst: 0.35 m, into the corner after 0.85 s, own view 0.00, faded 0.00, arm 0.40
  [FAIL] WG4 :: a host without one: 1 ticks, the worst: 0.48 m, into the corner after 0.00 s, own view 0.00, faded 0.00, arm 0.92
  [FAIL] WG2 :: the Flagon's upper floor, a host without one: 60 ticks, the worst: 0.46 m, looks round in the passage's end after 1.55 s, own view 0.00, faded 0.00, arm 0.54
  [FAIL] WG2 :: a host with its own view: 73 ticks, the worst: 0.35 m, into the corner after 0.85 s, own view 0.00, faded 0.00, arm 0.40
  [FAIL] WG4 :: a host with its own view: 1 ticks, the worst: 0.47 m, into the corner after 0.00 s, own view 0.00, faded 0.00, arm 0.92
  [FAIL] WG2 :: the Flagon's upper floor, a host with its own view: 61 ticks, the worst: 0.46 m, looks round in the passage's end after 1.55 s, own view 0.00, faded 0.00, arm 0.54
WHOLE OR GONE: 29 checks, 6 failed
```

**test_room_lens_places [--fixed-fps 60]** @ 31025fda (rc=4, 563 s)
```
  [FAIL] RP4 :: cottage: in or behind a wall in 16 ticks 332 at 4.4/0.0/-0.6 arm 2.06 own 0.0 mix 0.0 R; 333 at 4.4/0.0/-0.6 arm 2.06 own 0.0 mix 0.0 R; 480 at -0.0/0.0/0.0 arm 2.31 own 0.0 mix 0.0 R; 502 at -0.3/0.0/-0.7 arm 2.08 own 0.0 mix 0.0 R; 503 at -0.3/0.0/-0.7 arm 1.89 own 0.0 mix 0.0 R; 648 at -1.8/0.0/-3.6 arm 1.89 own 0.0 mix 0.0 R; 666 at -1.8/0.0/-3.6 arm 1.45 own 0.0 mix 0.0 R; 667 at -1.8/0.0/-3.6 arm 1.37 own 0.0 mix 0.0 R; 668 at -1.8/0.0/-3.6 arm 1.31 own 0.0 mix 0.0 R;  706 out at -1.8/0.0/-3.6 yaw 561 R arm 0.51 of 4.00 hips 0.00/0.00 own 1.0 mix 0.0, pitch -0.15 of -0.15
  [FAIL] RP4 :: home: in or behind a wall in 42 ticks 264 at -2.7/0.5/1.3 arm 0.98 own 0.0 mix 0.0 R; 265 at -2.7/0.5/1.3 arm 1.00 own 0.0 mix 0.0 R; 266 at -2.7/0.5/1.3 arm 1.01 own 0.0 mix 0.0 R; 267 at -2.7/0.5/1.3 arm 1.06 own 0.0 mix 0.0 R; 268 at -2.7/0.5/1.3 arm 1.10 own 0.0 mix 0.0 R; 310 at -2.7/0.5/1.3 arm 1.21 own 0.0 mix 0.0 R; 311 at -2.7/0.5/1.3 arm 1.21 own 0.0 mix 0.0 R; 312 at -2.7/0.5/1.3 arm 1.21 own 0.0 mix 0.0 R; 313 at -2.7/0.5/1.3 arm 1.07 own 0.0 mix 0.0 R;  497 out at -1.7/0.1/-0.1 yaw 915 R arm 0.25 of 0.41 hips 0.00/0.00 own 1.0 mix 0.0, pitch -0.15 of -0.15, fov 62 
  [FAIL] RP1 :: flagon: cut above the hips in 11 of 1911 ticks 872 cut at -4.5/0.0/-3.1 yaw 236 R arm 0.37 of 0.45 hips 0.01/-1.04 own 0.0 mix 0.0, pitch -0.81 of -0.15, fov 64 of +12, belt 0.96 of 0.96 up, lens 1.69 up, 0.62 off
  [FAIL] RP4 :: delve: in or behind a wall in 23 ticks 1423 at -8220.3/7.6/121.2 arm 0.50 own 0.0 mix 0.0 O; 1424 at -8220.3/7.6/121.2 arm 0.50 own 0.0 mix 0.0 O; 1425 at -8220.3/7.6/121.2 arm 0.50 own 0.0 mix 0.0 O; 1426 at -8220.3/7.6/121.2 arm 0.50 own 0.0 mix 0.0 O; 1427 at -8220.3/7.6/121.2 arm 0.50 own 0.0 mix 0.0 O; 1428 at -8220.3/7.6/121.2 arm 0.50 own 0.0 mix 0.0 O; 1429 at -8220.3/7.5/121.2 arm 0.50 own 0.0 mix 0.0 O; 16491 at -8218.9/7.6/120.9 arm 0.98 own 0.0 mix 0.0 R;  1038 out at -33.5/0.0/-3.3 yaw 85 O arm 0.30 of 1.74 hips 0.00/0.00 own 1.0 mix 0.0, pitch -0.15 of -0.15, fov 
```
