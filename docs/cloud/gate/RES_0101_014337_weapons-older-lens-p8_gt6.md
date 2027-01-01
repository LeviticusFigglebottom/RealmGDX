# Result 0101_014337_weapons-older-lens-p8_gt6 (FINAL, complete, by GT6)
- branch: claude/prod-weapons-older-lens @ eb1bef20; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **0 pass, 1 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 1

taken by GT6: suites test_room_lens_places, 01:44 UTC. **What is not named here is free.**

**The lens of the played code (eb1bef20), against the new one on 0cc82517 (lens8, 20 of 20; every line here is printed as a FAIL line, "RED" is what counts):**

| place | cut above the hips, old | new |
|---|---|---|
| cottage | **351 of 1315 ticks (27 %)** | 0 of 1316 |
| home | **478 of 1204 (40 %)** | 0 of 1204 |
| the Flagon | **360 of 1906 (19 %)** | 0 of 1906 |
| the dungeon | **486 of 3485 (14 %)** | 3 of 3625 |

All else is good on the old code too: no change to his own eyes, never in or behind a wall, nobody half gone. So the one thing the new lens cures here is the half body, and it cures it whole; its price is his own eyes in 8 % of the cottage's ticks and 2 % of the dungeon's. (The new figures are lens8's; lens12 is queued here.)

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_room_lens_places [--fixed-fps 60] | eb1bef20 | **FAIL** rc=4 | 195 | 5.0 | 0 |

**test_room_lens_places [--fixed-fps 60]** @ eb1bef20 (rc=4, 195 s)
```
  [FAIL] RP1 RED :: cottage: cut above the hips in 351 of 1315 ticks 29 cut at 0.2/0.0/-0.1 yaw -40 played arm 0.83 of 0.00 hips 0.04/-1.04 own 0.0 mix 0.0, pitch -0.10 of -0.15, fov 52 of +0, belt 0.96 of 0.00 up, lens 1.52 up, 0.93 off | 206 cut at 4.5/0.0/-3.1 yaw -126 played arm 0.93 of 0.00 hips 0.03/-1.01 own 0.0 mix 0.0, pitch -0.08 of -0.15, fov 52 of +0, belt 0.94 of 0.00 up, lens 1.54 up, 1.04 off | 293 cut at 4.4/0.0/-0.6 yaw -135 played arm 1.05 of 0.00 hips 0.02/-1.01 own 0.0 mix 0.0, pitch -0.06 of -0.15, fov 52 of +0, belt 0.97 of 0.00 up, lens 1.56 up, 1.06 off | 350 cut at 4.4
  [FAIL] RP2 ok :: cottage: 0 changes, his own eyes 0 % 
  [FAIL] RP3 ok :: cottage: a wall nearer than 0.8 m in 0 % 
  [FAIL] RP6 ok :: cottage: his own eyes 0 %, and a wall all the picture in 0 ticks 
  [FAIL] RP4 ok :: cottage: in or behind a wall in 0 ticks  
  [FAIL] RP5 ok :: cottage: somebody half gone in 0 ticks, more than one gone in 0 (people by: 0) 
  [FAIL] RP1 RED :: home: cut above the hips in 478 of 1204 ticks 1 cut at 0.0/0.0/0.0 yaw 90 played arm 0.30 of 0.00 hips -0.00/-2.58 own 0.0 mix 0.0, pitch -0.07 of -0.15, fov 52 of +0, belt 0.96 of 0.00 up, lens 1.44 up, 0.36 off | 34 cut at -0.3/0.0/0.1 yaw 119 played arm 0.84 of 0.00 hips -0.02/-1.02 own 0.0 mix 0.0, pitch -0.10 of -0.15, fov 52 of +0, belt 0.95 of 0.00 up, lens 1.52 up, 0.95 off | 58 cut at -0.2/0.0/0.7 yaw 160 played arm 0.30 of 0.00 hips -0.09/-2.52 own 0.0 mix 0.0, pitch -0.05 of -0.15, fov 52 of +0, belt 0.95 of 0.00 up, lens 1.44 up, 0.39 off | 121 cut at -0.6/0.0/2
  [FAIL] RP2 ok :: home: 0 changes, his own eyes 0 % 
  [FAIL] RP3 ok :: home: a wall nearer than 0.8 m in 1 % 
  [FAIL] RP6 ok :: home: his own eyes 0 %, and a wall all the picture in 0 ticks 
  [FAIL] RP4 ok :: home: in or behind a wall in 0 ticks  
  [FAIL] RP5 ok :: home: somebody half gone in 0 ticks, more than one gone in 0 (people by: 0) 
  [FAIL] RP1 RED :: flagon: cut above the hips in 360 of 1906 ticks 1 cut at 0.0/-0.1/2.2 yaw 0 played arm 0.98 of 0.00 hips -0.03/-1.01 own 0.0 mix 0.0, pitch -0.08 of -0.15, fov 52 of +0, belt 0.97 of 0.00 up, lens 1.55 up, 1.01 off | 276 cut at 4.2/0.0/-5.1 yaw -120 played arm 0.86 of 0.00 hips 0.04/-1.02 own 0.0 mix 0.0, pitch -0.10 of -0.15, fov 52 of +0, belt 0.95 of 0.00 up, lens 1.53 up, 0.97 off | 395 cut at 4.5/0.0/-2.2 yaw -95 played arm 0.74 of 0.00 hips -0.00/-1.08 own 0.0 mix 0.0, pitch -0.14 of -0.15, fov 52 of +0, belt 0.96 of 0.00 up, lens 1.51 up, 0.83 off | 423 cut at 4.5/0.
  [FAIL] RP2 ok :: flagon: 0 changes, his own eyes 0 % 
  [FAIL] RP3 ok :: flagon: a wall nearer than 0.8 m in 0 % 
  [FAIL] RP6 ok :: flagon: his own eyes 0 %, and a wall all the picture in 0 ticks 
  [FAIL] RP4 ok :: flagon: in or behind a wall in 0 ticks  
  [FAIL] RP5 ok :: flagon: somebody half gone in 0 ticks, more than one gone in 0 (people by: 1) 
  [FAIL] RP1 RED :: delve: cut above the hips in 486 of 3485 ticks 609 cut at -21.2/0.0/-0.0 yaw 450 played arm 0.90 of 0.00 hips -0.69/-1.05 own 0.0 mix 0.0, pitch -0.10 of -0.15, fov 52 of +0, belt 0.88 of 0.00 up, lens 1.53 up, 1.08 off | 1091 cut at -34.2/0.0/-3.2 yaw 480 played arm 1.00 of 0.00 hips -0.04/-1.02 own 0.0 mix 0.0, pitch -0.08 of -0.15, fov 52 of +0, belt 0.90 of 0.00 up, lens 1.55 up, 1.12 off | 1129 cut at -34.2/0.0/-3.1 yaw 548 played arm 0.58 of 0.00 hips -0.00/-1.17 own 0.0 mix 0.0, pitch -0.11 of -0.15, fov 56 of +0, belt 0.93 of 0.00 up, lens 1.40 up, 0.64 off | 1350 c
  [FAIL] RP2 ok :: delve: 0 changes, his own eyes 0 % 
  [FAIL] RP3 ok :: delve: a wall nearer than 0.8 m in 0 % 
  [FAIL] RP6 ok :: delve: his own eyes 0 %, and a wall all the picture in 0 ticks 
  [FAIL] RP4 ok :: delve: in or behind a wall in 0 ticks  
  [FAIL] RP5 ok :: delve: somebody half gone in 0 ticks, more than one gone in 0 (people by: 0) 
```
