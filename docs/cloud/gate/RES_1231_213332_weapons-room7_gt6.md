# Result 1231_213332_weapons-room7_gt6 (FINAL, complete, by GT6)
- branch: claude/prod-weapons-p8 @ 7126e1a2; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **0 pass, 2 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 1

taken by GT6: suites test_tall_foe_in_hall, test_room_lens_places, 21:34 UTC. **What is not named here is free.**

**test_tall_foe_in_hall on 7126e1a2: 3 of 7, and nearly there:** 1 of 24 pictures not whole in each host (4 and 3 on d22897e2), both times the same place: the corner, 1.5 m from a foe of 2.5 m, the arm 0.1 and 0.3 m. Without a view of his own he is still not in that picture at all. TF2: 122 and 119 of 1238 ticks (129 and 141), only the soles, a hair over the edge (-1.01, -1.02); that row alone would go green with the lens a finger higher or the bound at -1.03. TF3 (ceiling) stays green at 13 %.

**test_room_lens_places on 7126e1a2, rows and LENS lines whole** (d22897e2 for comparison: cottage 82 of 1345 cut, near wall 13 %; the Flagon 70 of 2266; home 6 changes; delve 98 of 16610):
```
LENS cottage: 475 ticks, ROOM 100 %, OUT 0 %, between 0.0 %, cut above the hips 10.3 %, 0 changes; nearest wall before the lens 0.00 m, nearer than 0.8 m 16.4 %
LENS cottage: 798 ticks, ROOM 87 %, OUT 11 %, between 1.6 %, cut above the hips 7.4 %, 1 changes; nearest wall before the lens 0.00 m, nearer than 0.8 m 19.8 %
LENS cottage: 1345 ticks, ROOM 92 %, OUT 7 %, between 1.0 %, cut above the hips 6.1 %, 2 changes; nearest wall before the lens 0.00 m, nearer than 0.8 m 12.8 %
LENS home: 627 ticks, ROOM 78 %, OUT 6 %, between 16.1 %, cut above the hips 1.9 %, 2 changes; nearest wall before the lens 0.04 m, nearer than 0.8 m 2.7 %
LENS home: 1247 ticks, ROOM 79 %, OUT 10 %, between 11.1 %, cut above the hips 1.0 %, 4 changes; nearest wall before the lens 0.04 m, nearer than 0.8 m 1.4 %
LENS home: 4447 ticks, ROOM 91 %, OUT 5 %, between 3.8 %, cut above the hips 0.3 %, 6 changes; nearest wall before the lens 0.04 m, nearer than 0.8 m 0.4 %
LENS flagon: 706 ticks, ROOM 91 %, OUT 3 %, between 5.9 %, cut above the hips 0.6 %, 2 changes; nearest wall before the lens 0.02 m, nearer than 0.8 m 0.8 %
LENS flagon: 1160 ticks, ROOM 94 %, OUT 2 %, between 3.6 %, cut above the hips 6.0 %, 2 changes; nearest wall before the lens 0.02 m, nearer than 0.8 m 8.7 %
LENS flagon: 2266 ticks, ROOM 97 %, OUT 1 %, between 1.9 %, cut above the hips 3.1 %, 2 changes; nearest wall before the lens 0.01 m, nearer than 0.8 m 5.2 %
delve: 5000 places to stand, far (-114, 0, -10), tight (-114, 0, -10) (1.32), up <null>, down <null>
LENS delve: 1299 ticks, ROOM 95 %, OUT 0 %, between 5.5 %, cut above the hips 3.8 %, 0 changes; nearest wall before the lens 0.01 m, nearer than 0.8 m 7.2 %
LENS delve: 16610 ticks, ROOM 99 %, OUT 0 %, between 1.0 %, cut above the hips 0.6 %, 0 changes; nearest wall before the lens 0.01 m, nearer than 0.8 m 1.1 %
  [FAIL] RP1 :: cottage: cut above the hips in 82 of 1345 ticks 397 cut at 4.4/0.0/-0.6 yaw 52 R arm 0.89 of 0.86 hips -0.39/-1.01 own 0.0 mix 0.0 | 686 cut at -1.8/0.0/-3.6 yaw 525 R arm 0.56 of 0.39 hips -0.10/-1.00 own 0.0 mix 0.0 | 809 cut at 0.1/0.0/-0.0 yaw 951 R arm 0.83 of 0.73 hips -0.43/-1.03 own 0.0 mix 0.0
  [PASS] RP2 :: cottage: 2 changes, his own eyes 7 % 
  [FAIL] RP3 :: cottage: a wall nearer than 0.8 m in 13 % 709 out at -1.8/0.0/-3.6 yaw 566 R arm 0.55 of 0.85 hips 0.00/0.00 own 1.0 mix 0.0
  [PASS] RP1 :: home: cut above the hips in 14 of 4447 ticks 
  [FAIL] RP2 :: home: 6 changes, his own eyes 5 % 419 out at -5.4/-0.6/8.7 yaw 95 O arm 0.32 of 1.64 hips 0.00/0.00 own 1.0 mix 0.0 | 1127 out at -4.7/-0.6/8.5 yaw 485 O arm 0.14 of 1.64 hips 0.00/0.00 own 1.0 mix 0.0 | 4334 out at -4.7/-0.6/8.5 yaw 845 O arm 0.14 of 1.64 hips 0.00/0.00 own 1.0 mix 0.0
  [PASS] RP3 :: home: a wall nearer than 0.8 m in 0 % 
  [FAIL] RP1 :: flagon: cut above the hips in 70 of 2266 ticks 268 cut at 6.9/-0.1/1.7 yaw -122 O arm 0.96 of 1.39 hips -0.39/-1.01 own 0.0 mix 0.0 | 522 cut at 14.1/0.6/-0.5 yaw 28 O arm 0.64 of 1.39 hips -0.45/-1.30 own 0.0 mix 0.0 | 1036 cut at -4.5/0.0/-3.1 yaw 256 R arm 0.86 of 0.85 hips 0.28/-1.00 own 0.0 mix 0.0
  [PASS] RP2 :: flagon: 2 changes, his own eyes 1 % 
  [PASS] RP3 :: flagon: a wall nearer than 0.8 m in 5 % 
  [FAIL] RP1 :: delve: cut above the hips in 98 of 16610 ticks 1180 cut at -34.2/0.0/-3.1 yaw 262 R arm 0.83 of 0.66 hips 0.25/-1.04 own 0.0 mix 0.0 | 16506 cut at -8218.9/7.6/120.9 yaw 84 R arm 0.85 of 0.84 hips 0.26/-1.00 own 0.0 mix 0.0
  [PASS] RP2 :: delve: 0 changes, his own eyes 0 % 
  [PASS] RP3 :: delve: a wall nearer than 0.8 m in 1 % 
```

**What the places say: seven of the eight cut places named have the hips at -1.00 to -1.04, a hair below the lower edge** (the same as the soles in test_tall_foe_in_hall, -1.01), with the arm at 0.56 to 0.96 m. Only one is truly cut: the Flagon at 14.1/0.6/-0.5, hips -1.30, arm 0.64. So a little more tilt or height while the arm is short should cure most of RP1 at once, in the cottage, the Flagon and the delve alike. The places named are samples, not every tick.
In the home the changes come at two spots, (-5.4, 8.7) and (-4.7, 8.5), where the arm falls to 0.32 and 0.14 m.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_tall_foe_in_hall | 7126e1a2 | **FAIL** rc=4 | 48 | 3.6 | 0 |
| test_room_lens_places [--fixed-fps 60] | 7126e1a2 | **FAIL** rc=5 | 634 | 5.3 | 0 |

**test_tall_foe_in_hall** @ 7126e1a2 (rc=4, 48 s)
```
  [FAIL] TF1 :: a host without one: 1 of 24 not whole: corner, 1.5 m, 2.5 tall: { "soles": (-0.18, -5.98), "head": (-0.34, 1.44), "his crest": (-0.19, 1.19), "he is not in it": (1.0, 0.0) } (arm 0.1, lens 1.5 up, pitch -0.18, fov 62, tight true)
  [FAIL] TF2 :: a host without one: 122 of 1238 ticks, at most 0.88 s on end ({ "soles": (0.22, -1.01) })
  [FAIL] TF1 :: a host with its own view: 1 of 24 not whole: corner, 1.5 m, 2.5 tall: { "soles": (0.18, -1.03), "his crest": (-0.5, 1.03) } (arm 0.3, lens 2.3 up, pitch -0.61, fov 83, tight true)
  [FAIL] TF2 :: a host with its own view: 119 of 1238 ticks, at most 0.38 s on end ({ "soles": (0.26, -1.02) })
TALL FOE IN HALL: 7 checks, 4 failed
```

**test_room_lens_places [--fixed-fps 60]** @ 7126e1a2 (rc=5, 634 s)
```
  [FAIL] RP1 :: cottage: cut above the hips in 82 of 1345 ticks 397 cut at 4.4/0.0/-0.6 yaw 52 R arm 0.89 of 0.86 hips -0.39/-1.01 own 0.0 mix 0.0 | 686 cut at -1.8/0.0/-3.6 yaw 525 R arm 0.56 of 0.39 hips -0.10/-1.00 own 0.0 mix 0.0 | 809 cut at 0.1/0.0/-0.0 yaw 951 R arm 0.83 of 0.73 hips -0.43/-1.03 own 0.0 mix 0.0
  [FAIL] RP3 :: cottage: a wall nearer than 0.8 m in 13 % 709 out at -1.8/0.0/-3.6 yaw 566 R arm 0.55 of 0.85 hips 0.00/0.00 own 1.0 mix 0.0
  [FAIL] RP2 :: home: 6 changes, his own eyes 5 % 419 out at -5.4/-0.6/8.7 yaw 95 O arm 0.32 of 1.64 hips 0.00/0.00 own 1.0 mix 0.0 | 1127 out at -4.7/-0.6/8.5 yaw 485 O arm 0.14 of 1.64 hips 0.00/0.00 own 1.0 mix 0.0 | 4334 out at -4.7/-0.6/8.5 yaw 845 O arm 0.14 of 1.64 hips 0.00/0.00 own 1.0 mix 0.0
  [FAIL] RP1 :: flagon: cut above the hips in 70 of 2266 ticks 268 cut at 6.9/-0.1/1.7 yaw -122 O arm 0.96 of 1.39 hips -0.39/-1.01 own 0.0 mix 0.0 | 522 cut at 14.1/0.6/-0.5 yaw 28 O arm 0.64 of 1.39 hips -0.45/-1.30 own 0.0 mix 0.0 | 1036 cut at -4.5/0.0/-3.1 yaw 256 R arm 0.86 of 0.85 hips 0.28/-1.00 own 0.0 mix 0.0
  [FAIL] RP1 :: delve: cut above the hips in 98 of 16610 ticks 1180 cut at -34.2/0.0/-3.1 yaw 262 R arm 0.83 of 0.66 hips 0.25/-1.04 own 0.0 mix 0.0 | 16506 cut at -8218.9/7.6/120.9 yaw 84 R arm 0.85 of 0.84 hips 0.26/-1.00 own 0.0 mix 0.0
```
