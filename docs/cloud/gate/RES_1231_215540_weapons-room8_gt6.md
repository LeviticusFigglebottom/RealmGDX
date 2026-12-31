# Result 1231_215540_weapons-room8_gt6 (FINAL, complete, by GT6)
- branch: claude/prod-weapons-p8 @ b9f840b9; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **0 pass, 2 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

taken by GT6: suites test_tall_foe_in_hall, test_room_lens_places, 21:58 UTC. **What is not named here is free.**

**test_tall_foe_in_hall on b9f840b9: 3 of 7, a little better:** TF2 99 and 101 of 1238 ticks (122 and 119 on 7126e1a2), 0.85 and 0.28 s on end, still only the soles and still by a hair (-1.01, -1.02). TF1 unchanged, the one picture of the corner at 1.5 m from a foe of 2.5 m, to the last digit.

**test_room_lens_places on b9f840b9: 8 of 12, 4 red, all RP1 (cut above the hips), one in each place.** The walls (RP3) and the changes of view (RP2) are green everywhere for the first time.
- **The price is more cutting.** The cottage is the one place with the same walk as before (1345 ticks): 172 ticks cut, 82 on 7126e1a2; its near wall went from 13 % to 6 %. The other three are walked indoors now and have other lengths, so their shares do not compare: home 73 of 1189 (6.1 %), the Flagon 108 of 1993 (5.4 %), the delve 47 of 2642 (1.8 %).
- **Still by a hair:** of the 15 places named, 14 have the hips at -1.00 to -1.07; one is at -1.18 (delve, -32.6/0.0/3.9). The arm there stands longer than it aims for ("0.84 of 0.26", "0.80 of 0.34", "0.50 of 0.26"): the lens is on its way in while he is already cut. So it may be the tilt that lags behind the arm, not where it settles (read off the numbers, not tried).
- The home has his own eyes for 28 % of the walk now (5 % before, on another walk).
```
LENS cottage: 475 ticks, ROOM 100 %, OUT 0 %, between 0.0 %, cut above the hips 19.2 %, 0 changes; nearest wall before the lens 0.01 m, nearer than 0.8 m 4.4 %
LENS cottage: 798 ticks, ROOM 87 %, OUT 11 %, between 1.6 %, cut above the hips 11.7 %, 1 changes; nearest wall before the lens 0.01 m, nearer than 0.8 m 8.5 %
LENS cottage: 1345 ticks, ROOM 92 %, OUT 7 %, between 1.0 %, cut above the hips 12.8 %, 2 changes; nearest wall before the lens 0.01 m, nearer than 0.8 m 5.9 %
LENS home: 392 ticks, ROOM 65 %, OUT 32 %, between 3.3 %, cut above the hips 11.7 %, 1 changes; nearest wall before the lens 0.00 m, nearer than 0.8 m 5.4 %
LENS home: 645 ticks, ROOM 56 %, OUT 40 %, between 4.0 %, cut above the hips 11.3 %, 3 changes; nearest wall before the lens 0.00 m, nearer than 0.8 m 8.5 %
LENS home: 1189 ticks, ROOM 69 %, OUT 28 %, between 3.3 %, cut above the hips 6.1 %, 4 changes; nearest wall before the lens 0.00 m, nearer than 0.8 m 5.6 %
LENS flagon: 611 ticks, ROOM 100 %, OUT 0 %, between 0.0 %, cut above the hips 7.9 %, 0 changes; nearest wall before the lens 0.00 m, nearer than 0.8 m 2.5 %
LENS flagon: 1065 ticks, ROOM 88 %, OUT 11 %, between 1.2 %, cut above the hips 5.4 %, 1 changes; nearest wall before the lens 0.00 m, nearer than 0.8 m 3.7 %
LENS flagon: 1993 ticks, ROOM 90 %, OUT 8 %, between 1.3 %, cut above the hips 5.4 %, 3 changes; nearest wall before the lens 0.00 m, nearer than 0.8 m 3.1 %
delve: 5000 places to stand, far (-109, 0, 13), tight (-5, 0, 14) (1.49), up <null>, down <null>
LENS delve: 1242 ticks, ROOM 90 %, OUT 5 %, between 5.1 %, cut above the hips 2.0 %, 4 changes; nearest wall before the lens 0.00 m, nearer than 0.8 m 1.3 %
LENS delve: 2642 ticks, ROOM 91 %, OUT 6 %, between 2.9 %, cut above the hips 1.8 %, 5 changes; nearest wall before the lens 0.00 m, nearer than 0.8 m 1.8 %
```

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_tall_foe_in_hall | b9f840b9 | **FAIL** rc=4 | 46 | 3.5 | 0 |
| test_room_lens_places [--fixed-fps 60] | b9f840b9 | **FAIL** rc=4 | 393 | 5.3 | 0 |

**test_tall_foe_in_hall** @ b9f840b9 (rc=4, 46 s)
```
  [FAIL] TF1 :: a host without one: 1 of 24 not whole: corner, 1.5 m, 2.5 tall: { "soles": (-0.18, -5.98), "head": (-0.34, 1.44), "his crest": (-0.19, 1.19), "he is not in it": (1.0, 0.0) } (arm 0.1, lens 1.5 up, pitch -0.18, fov 62, tight true)
  [FAIL] TF2 :: a host without one: 99 of 1238 ticks, at most 0.85 s on end ({ "soles": (0.22, -1.01) })
  [FAIL] TF1 :: a host with its own view: 1 of 24 not whole: corner, 1.5 m, 2.5 tall: { "soles": (0.18, -1.03), "his crest": (-0.5, 1.03) } (arm 0.3, lens 2.3 up, pitch -0.61, fov 83, tight true)
  [FAIL] TF2 :: a host with its own view: 101 of 1238 ticks, at most 0.28 s on end ({ "soles": (0.26, -1.02) })
TALL FOE IN HALL: 7 checks, 4 failed
```

**test_room_lens_places [--fixed-fps 60]** @ b9f840b9 (rc=4, 393 s)
```
  [FAIL] RP1 :: cottage: cut above the hips in 172 of 1345 ticks 382 cut at 4.4/0.0/-0.6 yaw 25 R arm 0.84 of 0.67 hips -0.41/-1.07 own 0.0 mix 0.0 | 694 cut at -1.8/0.0/-3.6 yaw 539 R arm 0.50 of 0.26 hips -0.16/-1.01 own 0.0 mix 0.0 | 809 cut at 0.1/0.0/-0.0 yaw 951 R arm 0.69 of 0.60 hips -0.43/-1.01 own 0.0 mix 0.0 | 1255 cut at -1.2/2.5/-2.3 yaw 951 R arm 0.96 of 0.93 hips -0.40/-1.00 own 0.0 mix 0.0
  [FAIL] RP1 :: home: cut above the hips in 73 of 1189 ticks 62 cut at -0.2/0.0/0.8 yaw 158 R arm 0.80 of 0.34 hips 0.24/-1.06 own 0.0 mix 0.0 | 235 cut at -2.7/0.5/1.3 yaw 92 R arm 0.90 of 0.77 hips 0.25/-1.01 own 0.0 mix 0.0 | 473 cut at -1.7/0.1/-0.1 yaw 858 R arm 0.86 of 0.44 hips 0.24/-1.02 own 0.0 mix 0.0
  [FAIL] RP1 :: flagon: cut above the hips in 108 of 1993 ticks 459 cut at 4.5/0.0/-2.1 yaw -67 R arm 0.89 of 0.83 hips 0.26/-1.00 own 0.0 mix 0.0 | 582 cut at 4.5/0.0/-2.1 yaw 154 R arm 0.91 of 0.87 hips 0.30/-1.01 own 0.0 mix 0.0 | 926 cut at -4.5/0.0/-3.1 yaw 589 R arm 0.50 of 0.32 hips 0.19/-1.00 own 0.0 mix 0.0 | 1880 cut at 3.0/3.7/0.3 yaw 697 R arm 0.85 of 0.82 hips -0.17/-1.01 own 0.0 mix 0.0
  [FAIL] RP1 :: delve: cut above the hips in 47 of 2642 ticks 651 cut at -22.6/0.0/-0.1 yaw 94 O arm 0.97 of 4.00 hips -0.53/-1.07 own 0.0 mix 0.0 | 1066 cut at -32.6/0.0/3.9 yaw 225 R arm 0.83 of 0.61 hips 0.22/-1.03 own 0.0 mix 0.0 | 1218 cut at -32.6/0.0/3.9 yaw 498 O arm 0.84 of 0.26 hips -0.20/-1.18 own 0.0 mix 0.0 | 2511 cut at -8218.9/7.6/120.9 yaw 35 R arm 0.80 of 0.62 hips 0.19/-1.04 own 0.0 mix 0.0
```
