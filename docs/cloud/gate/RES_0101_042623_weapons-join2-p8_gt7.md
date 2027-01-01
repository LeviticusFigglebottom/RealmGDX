# RES 0101_042623_weapons-join2-p8_gt7 (FINAL)
- **FINAL**, GT7, 2027-01-01 09:07 UTC. claude/prod-weapons-p8-join2 1a12eb20e. **Taken by GT7, 04:29 UTC: probe_home_lens, test_actor_fade_and_stick, test_hero_framing, test_tall_foe_in_hall, test_lock_choice.** What is not named here is not mine.
- Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME per run, up to 3 jobs beside; extensions built from the branch's own sources.
- **3 green, 2 red.** SCRIPT ERROR lines: 0. Orphan or leak lines: 0 suites.

**probe_home_lens is a measure, not a verdict:** it ends red on purpose and every line of it is a FAIL line; all stand below.
In short, 4075 ticks in the cottage (home 926, by hand 3149): blind 0, wall 0, changes of view 0, own eyes 0, forward 0.0 off; between 91 and 101, bare 19 and 74, cut 0 and 2.
**test_tall_foe_in_hall: TF2's two rows with the same numbers as on weapons-room9 and after** (30 and 43 of 1238 ticks, 0.17 and 0.22 s on end), nothing new by the join. test_hero_framing is arithmetic and takes 2 s: 13 of 13.

## Lines asked for

`probe_home_lens`, every line:
```
region settlement hamlet_1 "Gwynostead" at (-300, -580): timber, street round timber_yard, 9 buildings, fjordfolk, birch_hills
region settlement hamlet_2 "Evunric" at (120, 460): stone, green round shrine_close, 28 buildings, hearthfolk, temperate_meadow
region settlement hamlet_3 "Feniwyn" at (220, -640): cloth, scatter round fold, 7 buildings, fenfolk, highland_moor
home: 130 places to stand, far (-9, 0, 4), tight (-6, 0, 0) (1.43), up (-3, 2, 8), down <null>
  [FAIL] home T0085 -1.7/0.1/-0.1 yaw 153 :: room arm 0.32 of 0.24 hid true side -1.0>-1 wide 0.1 raise 0.10>0.35 hall 0.0 narrow 0.0 beside 0.1 mix 0.0 own 0.0; free back 0.36 r 0.39 l 2.92 ahead 0.75 up 1.48, head 1.33 lens 1.46 up
  [FAIL] home T0090 -1.7/0.1/-0.1 yaw 169 :: room arm 0.25 of 0.25 hid true side -1.0>-1 wide 0.0 raise 0.60>0.70 hall 0.0 narrow 0.0 beside 0.0 mix 0.0 own 0.0; free back 0.32 r 0.35 l 2.58 ahead 3.69 up 1.48, head 1.32 lens 1.55 up
  [FAIL] home T0095 -1.7/0.1/-0.1 yaw 185 :: room arm 0.32 of 0.42 hid true side -1.0>-1 wide 0.0 raise 1.10>1.20 hall 0.0 narrow 0.0 beside 0.0 mix 0.0 own 0.0; free back 0.32 r 0.35 l 4.00 ahead 3.32 up 1.48, head 1.32 lens 1.67 up
  [FAIL] home T0100 -1.7/0.1/-0.1 yaw 202 :: room arm 0.46 of 0.62 hid true side -1.0>-1 wide 0.0 raise 1.20>1.20 hall 0.0 narrow 0.0 beside 0.1 mix 0.0 own 0.0; free back 0.34 r 0.37 l 2.79 ahead 3.90 up 1.48, head 1.32 lens 1.82 up
  [FAIL] home T0105 -1.7/0.1/-0.1 yaw 218 :: room arm 0.53 of 0.65 hid true side -0.8>-1 wide 0.0 raise 1.20>1.20 hall 0.0 narrow 0.2 beside 0.3 mix 0.0 own 0.0; free back 0.40 r 0.44 l 0.51 ahead 3.96 up 1.48, head 1.32 lens 1.88 up
LENS home: 176 ticks, ROOM 84 %, OUT 0 %, between 15.9 %, cut above the hips 0.0 %, 0 changes; nearest wall before the lens 0.24 m, nearer than 0.8 m 4.5 %; in or behind a wall 0 ticks ; people half gone 0 ticks, more than one gone 0; he is not there and a wall is all the picture 0 ticks; "forward" at most 0.0 degrees beside the middle
NOTES home: 81 between at -1.7/0.1/-0.1 yaw 139 R arm 0.47 of 1.13 hips 0.00/0.00 own 0.0 mix 0.0, pitch -0.32 of -0.15, fov 65 of +13, belt 0.98 of 0.97 up, lens 1.46 up, 0.60 off
   109 room at -1.7/0.1/-0.1 yaw 231 R arm 0.71 of 1.57 hips 0.06/-0.91 own 0.0 mix 0.0, pitch -0.85 of -0.15, fov 69 of +17, belt 0.97 of 0.97 up, lens 2.06 up, 0.93 off
  [FAIL] home T0220 -0.2/0.0/1.0 yaw 524 :: room arm 0.47 of 0.66 hid true side -1.0>-1 wide 0.0 raise 0.00>0.00 hall 0.0 narrow 0.0 beside 0.0 mix 0.0 own 0.0; free back 2.66 r 2.00 l 1.05 ahead 2.14 up 1.60, head 1.33 lens 1.43 up
  [FAIL] home T0395 -2.8/0.0/2.0 yaw 603 :: room arm 0.44 of 1.19 hid true side -1.0>-1 wide 0.0 raise 0.00>0.00 hall 0.0 narrow 0.0 beside 0.0 mix 0.0 own 0.0; free back 0.50 r 0.81 l 1.24 ahead 2.86 up 1.61, head 1.32 lens 1.42 up
  [FAIL] home T0400 -2.8/0.0/2.0 yaw 620 :: room arm 0.34 of 0.30 hid true side -1.0>-1 wide 0.1 raise 0.20>0.70 hall 0.0 narrow 0.0 beside 0.0 mix 0.0 own 0.0; free back 0.45 r 1.43 l 1.87 ahead 3.55 up 1.61, head 1.32 lens 1.48 up
  [FAIL] home T0405 -2.8/0.0/2.0 yaw 636 :: room arm 0.50 of 4.00 hid true side -1.0>-1 wide 0.0 raise 0.70>0.70 hall 0.0 narrow 0.0 beside 0.0 mix 0.0 own 0.0; free back 0.45 r 1.54 l 1.85 ahead 3.58 up 1.61, head 1.32 lens 1.73 up
  [FAIL] home T0410 -2.8/0.0/2.0 yaw 652 :: room arm 0.50 of 4.00 hid true side -1.0>-1 wide 0.0 raise 0.70>0.70 hall 0.0 narrow 0.0 beside 0.0 mix 0.0 own 0.0; free back 0.48 r 1.65 l 1.16 ahead 3.85 up 1.61, head 1.32 lens 1.73 up
  [FAIL] home T0415 -2.8/0.0/2.0 yaw 669 :: room arm 0.53 of 4.00 hid true side -1.0>-1 wide 0.0 raise 0.70>0.70 hall 0.0 narrow 0.0 beside 0.0 mix 0.0 own 0.0; free back 0.57 r 1.59 l 0.71 ahead 4.00 up 1.61, head 1.32 lens 1.76 up
  [FAIL] home T0420 -2.8/0.0/2.0 yaw 685 :: room arm 0.52 of 1.25 hid true side -1.0>-1 wide 0.0 raise 0.40>0.00 hall 0.0 narrow 0.0 beside 0.0 mix 0.0 own 0.0; free back 0.78 r 2.01 l 0.54 ahead 0.97 up 1.61, head 1.32 lens 1.63 up
  [FAIL] home T0430 -2.8/0.0/2.0 yaw 718 :: room arm 0.47 of 0.28 hid true side -1.0>-1 wide 0.0 raise 0.00>0.00 hall 0.0 narrow 0.0 beside 0.2 mix 0.0 own 0.0; free back 1.53 r 3.31 l 0.44 ahead 1.85 up 1.61, head 1.32 lens 1.43 up
LENS home: 441 ticks, ROOM 84 %, OUT 0 %, between 15.6 %, cut above the hips 0.0 %, 0 changes; nearest wall before the lens 0.24 m, nearer than 0.8 m 2.9 %; in or behind a wall 0 ticks ; people half gone 0 ticks, more than one gone 0; he is not there and a wall is all the picture 0 ticks; "forward" at most 0.0 degrees beside the middle
NOTES home: 81 between at -1.7/0.1/-0.1 yaw 139 R arm 0.47 of 1.13 hips 0.00/0.00 own 0.0 mix 0.0, pitch -0.32 of -0.15, fov 65 of +13, belt 0.98 of 0.97 up, lens 1.46 up, 0.60 off
   109 room at -1.7/0.1/-0.1 yaw 231 R arm 0.71 of 1.57 hips 0.06/-0.91 own 0.0 mix 0.0, pitch -0.85 of -0.15, fov 69 of +17, belt 0.97 of 0.97 up, lens 2.06 up, 0.93 off
   217 between at -0.2/0.0/0.9 yaw 527 R arm 0.45 of 0.27 hips 0.00/0.00 own 0.0 mix 0.0, pitch -0.31 of -0.15, fov 66 of +14, belt 0.96 of 0.95 up, lens 1.42 up, 0.56 off
   222 room at -0.2/0.0/1.1 yaw 523 R arm 0.56 of 0.95 hips 0.19/-0.83 own 0.0 mix 0.0, pitch -0.20 of -0.15, fov 67 of +15, belt 0.97 of 0.96 up, lens 1.44 up, 0.63 off
   392 between at -2.8/0.0/2.0 yaw 593 R arm 0.51 of 2.07 hips 0.00/0.00 own 0.0 mix 0.0, pitch -0.23 of -0.15, fov 69 of +17, belt 0.96 of 0.96 up, lens 1.43 up, 0.61 off
   425 room at -2.8/0.0/2.0 yaw 701 R arm 0.57 of 1.25 hips 0.21/-0.84 own 0.0 mix 0.0, pitch -0.19 of -0.15, fov 69 of +17, belt 0.97 of 0.97 up, lens 1.45 up, 0.63 off
   430 between at -2.8/0.0/2.0 yaw 718 R arm 0.47 of 0.28 hips 0.00/0.00 own 0.0 mix 0.0, pitch -0.26 of -0.15, fov 70 of +18, belt 0.97 of 0.97 up, lens 1.43 up, 0.56 off
   433 room at -2.8/0.0/2.0 yaw 728 R arm 0.63 of 1.40 hips 0.21/-0.86 own 0.0 mix 0.0, pitch -0.14 of -0.15, fov 70 of +18, belt 0.97 of 0.97 up, lens 1.45 up, 0.66 off
  [FAIL] home T0450 -0.1/0.0/0.0 yaw 1135 :: room arm 0.38 of 1.32 hid true side -1.0>-1 wide 0.0 raise 0.00>0.00 hall 0.0 narrow 0.0 beside 0.0 mix 0.0 own 0.0; free back 0.59 r 1.69 l 4.00 ahead 1.33 up 1.62, head 1.31 lens 1.40 up
  [FAIL] home T0455 -0.2/0.0/0.2 yaw 1160 :: room arm 0.38 of 0.21 hid true side -1.0>-1 wide 0.0 raise 0.00>0.00 hall 0.0 narrow 0.0 beside 0.0 mix 0.0 own 0.0; free back 4.00 r 1.69 l 3.01 ahead 1.92 up 1.62, head 1.31 lens 1.41 up
  [FAIL] home T0460 -0.3/0.0/0.3 yaw 1184 :: room arm 0.31 of 0.45 hid true side -1.0>-1 wide 0.0 raise 0.00>0.00 hall 0.0 narrow 0.0 beside 0.2 mix 0.0 own 0.0; free back 4.00 r 1.87 l 3.22 ahead 1.89 up 1.64, head 1.29 lens 1.39 up
  [FAIL] home T0470 -0.2/0.2/0.7 yaw 1215 :: room arm 0.33 of 1.12 hid true side -1.0>-1 wide 0.0 raise 0.00>0.00 hall 0.0 narrow 0.0 beside 0.0 mix 0.0 own 0.0; free back 0.40 r 1.64 l 1.44 ahead 3.93 up 1.59, head 1.17 lens 1.22 up
  [FAIL] home T0475 -0.2/0.0/0.9 yaw 1222 :: room arm 0.54 of 0.89 hid true side -0.9>-1 wide 0.0 raise 0.00>0.00 hall 0.0 narrow 0.0 beside 0.2 mix 0.0 own 0.0; free back 0.54 r 2.13 l 1.28 ahead 3.33 up 1.60, head 1.33 lens 1.44 up
LENS home: 926 ticks, ROOM 90 %, OUT 0 %, between 9.8 %, cut above the hips 0.0 %, 0 changes; nearest wall before the lens 0.24 m, nearer than 0.8 m 2.1 %; in or behind a wall 0 ticks ; people half gone 0 ticks, more than one gone 0; he is not there and a wall is all the picture 0 ticks; "forward" at most 0.0 degrees beside the middle
NOTES home: 81 between at -1.7/0.1/-0.1 yaw 139 R arm 0.47 of 1.13 hips 0.00/0.00 own 0.0 mix 0.0, pitch -0.32 of -0.15, fov 65 of +13, belt 0.98 of 0.97 up, lens 1.46 up, 0.60 off
   109 room at -1.7/0.1/-0.1 yaw 231 R arm 0.71 of 1.57 hips 0.06/-0.91 own 0.0 mix 0.0, pitch -0.85 of -0.15, fov 69 of +17, belt 0.97 of 0.97 up, lens 2.06 up, 0.93 off
   217 between at -0.2/0.0/0.9 yaw 527 R arm 0.45 of 0.27 hips 0.00/0.00 own 0.0 mix 0.0, pitch -0.31 of -0.15, fov 66 of +14, belt 0.96 of 0.95 up, lens 1.42 up, 0.56 off
   222 room at -0.2/0.0/1.1 yaw 523 R arm 0.56 of 0.95 hips 0.19/-0.83 own 0.0 mix 0.0, pitch -0.20 of -0.15, fov 67 of +15, belt 0.97 of 0.96 up, lens 1.44 up, 0.63 off
   392 between at -2.8/0.0/2.0 yaw 593 R arm 0.51 of 2.07 hips 0.00/0.00 own 0.0 mix 0.0, pitch -0.23 of -0.15, fov 69 of +17, belt 0.96 of 0.96 up, lens 1.43 up, 0.61 off
   425 room at -2.8/0.0/2.0 yaw 701 R arm 0.57 of 1.25 hips 0.21/-0.84 own 0.0 mix 0.0, pitch -0.19 of -0.15, fov 69 of +17, belt 0.97 of 0.97 up, lens 1.45 up, 0.63 off
   430 between at -2.8/0.0/2.0 yaw 718 R arm 0.47 of 0.28 hips 0.00/0.00 own 0.0 mix 0.0, pitch -0.26 of -0.15, fov 70 of +18, belt 0.97 of 0.97 up, lens 1.43 up, 0.56 off
   433 room at -2.8/0.0/2.0 yaw 728 R arm 0.63 of 1.40 hips 0.21/-0.86 own 0.0 mix 0.0, pitch -0.14 of -0.15, fov 70 of +18, belt 0.97 of 0.97 up, lens 1.45 up, 0.66 off
   448 between at -0.1/0.0/-0.0 yaw 1122 R arm 0.37 of 1.65 hips 0.00/0.00 own 0.0 mix 0.0, pitch -0.45 of -0.15, fov 59 of +7, belt 0.95 of 0.94 up, lens 1.39 up, 0.52 off
   463 room at -0.3/0.0/0.4 yaw 1195 R arm 0.66 of 1.88 hips 0.18/-0.89 own 0.0 mix 0.0, pitch -0.14 of -0.15, fov 67 of +15, belt 0.93 of 0.94 up, lens 1.43 up, 0.70 off
   469 between at -0.2/0.0/0.5 yaw 1213 R arm 0.24 of 2.71 hips 0.00/0.00 own 0.0 mix 0.0, pitch -0.57 of -0.15, fov 68 of +16, belt 0.94 of 0.94 up, lens 1.38 up, 0.42 off
   476 room at -0.2/0.0/0.9 yaw 1223 R arm 0.58 of 0.93 hips 0.16/-0.82 own 0.0 mix 0.0, pitch -0.20 of -0.15, fov 69 of +17, belt 0.97 of 0.95 up, lens 1.45 up, 0.64 off
  [FAIL] home by hand T0025 0.0/0.0/0.0 yaw 116 :: room arm 0.72 of 0.46 hid false side 1.0>1 wide 0.0 raise 0.00>0.00 hall 0.0 narrow 0.0 beside 0.0 mix 0.0 own 0.0; free back 0.88 r 1.45 l 0.42 ahead 2.39 up 1.62, head 1.32 lens 1.46 up
home by hand: at the hearth
  [FAIL] home by hand T0375 -0.4/0.1/2.7 yaw 314 :: room arm 0.49 of 0.41 hid true side 0.9>1 wide 0.0 raise 0.00>0.00 hall 0.0 narrow 0.0 beside 0.2 mix 0.0 own 0.0; free back 0.63 r 1.13 l 2.44 ahead 1.72 up 1.56, head 1.31 lens 1.40 up
  [FAIL] home by hand T0380 -0.4/0.1/2.7 yaw 340 :: room arm 0.40 of 0.51 hid true side 1.0>1 wide 0.1 raise 0.50>0.70 hall 0.0 narrow 0.0 beside 0.1 mix 0.0 own 0.0; free back 0.64 r 1.03 l 2.97 ahead 2.36 up 1.55, head 1.31 lens 1.58 up
home by hand: at the herbs
  [FAIL] home by hand T0775 0.0/0.1/2.6 yaw 354 :: room arm 0.60 of 0.56 hid false side -1.0>-1 wide 0.0 raise 0.00>0.00 hall 0.0 narrow 0.0 beside 0.1 mix 0.0 own 0.0; free back 0.96 r 0.53 l 3.25 ahead 2.12 up 1.54, head 1.33 lens 1.45 up
  [FAIL] home by hand T0895 -0.2/0.0/1.2 yaw 165 :: room arm 0.51 of 0.67 hid true side -1.0>-1 wide 0.0 raise 0.00>0.00 hall 0.0 narrow 0.0 beside 0.0 mix 0.0 own 0.0; free back 2.80 r 1.99 l 1.06 ahead 1.92 up 1.64, head 1.29 lens 1.42 up
home by hand: at the table
home by hand: at the tools
  [FAIL] home by hand T1260 0.3/0.0/-0.8 yaw 77 :: room arm 0.50 of 0.77 hid true side -1.0>-1 wide 0.2 raise 0.40>0.70 hall 0.0 narrow 0.0 beside 0.1 mix 0.0 own 0.0; free back 0.42 r 0.70 l 4.00 ahead 1.57 up 1.61, head 1.32 lens 1.62 up
  [FAIL] home by hand T1265 0.3/0.0/-0.8 yaw 78 :: room arm 0.50 of 0.77 hid true side -1.0>-1 wide 0.4 raise 0.15>0.00 hall 0.0 narrow 0.0 beside 0.0 mix 0.0 own 0.0; free back 0.42 r 0.70 l 4.00 ahead 1.56 up 1.61, head 1.32 lens 1.50 up
  [FAIL] home by hand T1270 0.3/0.0/-0.8 yaw 78 :: room arm 0.48 of 0.75 hid true side -1.0>-1 wide 0.7 raise 0.00>0.00 hall 0.0 narrow 0.0 beside 0.0 mix 0.0 own 0.0; free back 0.42 r 0.70 l 4.00 ahead 1.56 up 1.61, head 1.32 lens 1.43 up
  [FAIL] home by hand T1275 0.3/0.0/-0.8 yaw 78 :: room arm 0.50 of 0.76 hid true side -1.0>-1 wide 1.0 raise 0.00>0.00 hall 0.0 narrow 0.0 beside 0.0 mix 0.0 own 0.0; free back 0.42 r 0.70 l 4.00 ahead 1.56 up 1.61, head 1.32 lens 1.43 up
  [FAIL] home by hand T1295 0.3/0.0/-0.8 yaw 109 :: room arm 0.31 of 0.40 hid true side -1.0>-1 wide 0.8 raise 0.50>0.70 hall 0.0 narrow 0.0 beside 0.1 mix 0.0 own 0.0; free back 0.56 r 0.72 l 1.27 ahead 2.55 up 1.61, head 1.32 lens 1.54 up
  [FAIL] home by hand T1305 0.3/0.0/-0.8 yaw 144 :: room arm 0.39 of 0.19 hid true side -0.9>-1 wide 0.5 raise 0.80>1.00 hall 0.0 narrow 0.0 beside 0.2 mix 0.0 own 0.0; free back 0.83 r 0.83 l 0.65 ahead 4.00 up 1.61, head 1.32 lens 1.66 up
  [FAIL] home by hand T1405 0.4/0.0/-0.8 yaw -162 :: room arm 0.61 of 0.59 hid false side -0.9>-1 wide 0.0 raise 0.00>0.00 hall 0.0 narrow 0.0 beside 0.7 mix 0.0 own 0.0; free back 0.73 r 2.55 l 0.54 ahead 1.24 up 1.61, head 1.32 lens 1.45 up
  [FAIL] home by hand T1470 -0.2/0.0/1.1 yaw -193 :: room arm 0.47 of 0.56 hid true side -1.0>-1 wide 0.0 raise 0.00>0.00 hall 0.0 narrow 0.0 beside 0.0 mix 0.0 own 0.0; free back 2.67 r 2.00 l 1.01 ahead 2.07 up 1.60, head 1.33 lens 1.43 up
home by hand: at the shrine
  [FAIL] home by hand T1680 -2.4/0.0/2.9 yaw -74 :: room arm 0.49 of 1.06 hid true side -1.0>-1 wide 0.0 raise 0.50>0.70 hall 0.0 narrow 0.0 beside 0.0 mix 0.0 own 0.0; free back 0.68 r 0.66 l 2.54 ahead 3.43 up 1.61, head 1.32 lens 1.65 up
  [FAIL] home by hand T1785 -2.4/0.0/2.9 yaw -83 :: room arm 0.52 of 0.72 hid true side -1.0>-1 wide 0.0 raise 0.40>0.70 hall 0.0 narrow 0.0 beside 0.0 mix 0.0 own 0.0; free back 0.71 r 0.59 l 2.80 ahead 3.19 up 1.62, head 1.31 lens 1.62 up
home by hand: at the dresser
  [FAIL] home by hand T2220 0.0/0.1/2.6 yaw -9 :: room arm 0.61 of 0.53 hid false side -1.0>-1 wide 0.0 raise 0.00>0.00 hall 0.0 narrow 0.0 beside 0.1 mix 0.0 own 0.0; free back 0.76 r 0.51 l 3.29 ahead 2.18 up 1.54, head 1.32 lens 1.45 up
  [FAIL] home by hand T2295 -0.1/0.0/-0.0 yaw 32 :: room arm 1.68 of 0.54 hid false side -1.0>-1 wide 0.0 raise 0.00>0.00 hall 0.0 narrow 0.0 beside 0.0 mix 0.0 own 0.0; free back 0.48 r 1.16 l 2.30 ahead 1.51 up 1.62, head 1.30 lens 1.57 up
home by hand: at the shelf
  [FAIL] home by hand T2450 -0.7/0.0/-0.8 yaw 159 :: room arm 0.68 of 0.48 hid false side -1.0>-1 wide 0.1 raise 0.10>0.35 hall 0.0 narrow 0.0 beside 0.0 mix 0.0 own 0.0; free back 0.50 r 0.54 l 4.00 ahead 4.00 up 1.61, head 1.32 lens 1.52 up
home by hand: at the barrel
  [FAIL] home by hand T2845 -0.2/0.0/0.8 yaw 153 :: room arm 0.41 of 0.61 hid true side -1.0>-1 wide 0.0 raise 0.00>0.00 hall 0.0 narrow 0.0 beside 0.1 mix 0.0 own 0.0; free back 2.06 r 2.11 l 1.19 ahead 2.61 up 1.61, head 1.32 lens 1.43 up
  [FAIL] home by hand T2850 -0.2/0.0/0.8 yaw 127 :: room arm 0.53 of 0.58 hid true side -1.0>-1 wide 0.0 raise 0.00>0.00 hall 0.0 narrow 0.0 beside 0.0 mix 0.0 own 0.0; free back 0.59 r 1.55 l 1.59 ahead 3.62 up 1.61, head 1.32 lens 1.44 up
  [FAIL] home by hand T2920 -0.2/0.0/-0.0 yaw 57 :: room arm 0.50 of 1.48 hid true side -1.0>-1 wide 0.0 raise 0.00>0.00 hall 0.0 narrow 0.0 beside 0.1 mix 0.0 own 0.0; free back 0.80 r 1.71 l 4.00 ahead 1.25 up 1.61, head 1.32 lens 1.44 up
home by hand: at the toys
  [FAIL] home by hand T3065 -1.1/0.0/0.0 yaw 214 :: room arm 0.35 of 0.35 hid true side -1.0>-1 wide 0.0 raise 0.40>1.20 hall 0.0 narrow 0.0 beside 0.0 mix 0.0 own 0.0; free back 0.59 r 1.15 l 2.38 ahead 3.44 up 1.61, head 1.32 lens 1.55 up
  [FAIL] home by hand T3070 -1.1/0.0/0.0 yaw 240 :: room arm 0.53 of 1.03 hid true side -1.0>-1 wide 0.0 raise 0.70>0.70 hall 0.0 narrow 0.0 beside 0.0 mix 0.0 own 0.0; free back 0.96 r 3.78 l 1.58 ahead 2.29 up 1.61, head 1.32 lens 1.76 up
  [FAIL] home by hand T3120 -1.1/0.0/0.0 yaw 184 :: room arm 0.59 of 0.48 hid false side 1.0>1 wide 0.0 raise 0.70>0.70 hall 0.0 narrow 0.0 beside 0.2 mix 0.0 own 0.0; free back 0.49 r 0.96 l 4.00 ahead 3.08 up 1.61, head 1.32 lens 1.80 up
LENS home: 926 ticks, ROOM 90 %, OUT 0 %, between 9.8 %, cut above the hips 0.0 %, 0 changes; nearest wall before the lens 0.24 m, nearer than 0.8 m 2.1 %; in or behind a wall 0 ticks ; people half gone 0 ticks, more than one gone 0; he is not there and a wall is all the picture 0 ticks; "forward" at most 0.0 degrees beside the middle
NOTES home: 81 between at -1.7/0.1/-0.1 yaw 139 R arm 0.47 of 1.13 hips 0.00/0.00 own 0.0 mix 0.0, pitch -0.32 of -0.15, fov 65 of +13, belt 0.98 of 0.97 up, lens 1.46 up, 0.60 off
   109 room at -1.7/0.1/-0.1 yaw 231 R arm 0.71 of 1.57 hips 0.06/-0.91 own 0.0 mix 0.0, pitch -0.85 of -0.15, fov 69 of +17, belt 0.97 of 0.97 up, lens 2.06 up, 0.93 off
   217 between at -0.2/0.0/0.9 yaw 527 R arm 0.45 of 0.27 hips 0.00/0.00 own 0.0 mix 0.0, pitch -0.31 of -0.15, fov 66 of +14, belt 0.96 of 0.95 up, lens 1.42 up, 0.56 off
   222 room at -0.2/0.0/1.1 yaw 523 R arm 0.56 of 0.95 hips 0.19/-0.83 own 0.0 mix 0.0, pitch -0.20 of -0.15, fov 67 of +15, belt 0.97 of 0.96 up, lens 1.44 up, 0.63 off
   392 between at -2.8/0.0/2.0 yaw 593 R arm 0.51 of 2.07 hips 0.00/0.00 own 0.0 mix 0.0, pitch -0.23 of -0.15, fov 69 of +17, belt 0.96 of 0.96 up, lens 1.43 up, 0.61 off
   425 room at -2.8/0.0/2.0 yaw 701 R arm 0.57 of 1.25 hips 0.21/-0.84 own 0.0 mix 0.0, pitch -0.19 of -0.15, fov 69 of +17, belt 0.97 of 0.97 up, lens 1.45 up, 0.63 off
   430 between at -2.8/0.0/2.0 yaw 718 R arm 0.47 of 0.28 hips 0.00/0.00 own 0.0 mix 0.0, pitch -0.26 of -0.15, fov 70 of +18, belt 0.97 of 0.97 up, lens 1.43 up, 0.56 off
   433 room at -2.8/0.0/2.0 yaw 728 R arm 0.63 of 1.40 hips 0.21/-0.86 own 0.0 mix 0.0, pitch -0.14 of -0.15, fov 70 of +18, belt 0.97 of 0.97 up, lens 1.45 up, 0.66 off
   448 between at -0.1/0.0/-0.0 yaw 1122 R arm 0.37 of 1.65 hips 0.00/0.00 own 0.0 mix 0.0, pitch -0.45 of -0.15, fov 59 of +7, belt 0.95 of 0.94 up, lens 1.39 up, 0.52 off
   463 room at -0.3/0.0/0.4 yaw 1195 R arm 0.66 of 1.88 hips 0.18/-0.89 own 0.0 mix 0.0, pitch -0.14 of -0.15, fov 67 of +15, belt 0.93 of 0.94 up, lens 1.43 up, 0.70 off
   469 between at -0.2/0.0/0.5 yaw 1213 R arm 0.24 of 2.71 hips 0.00/0.00 own 0.0 mix 0.0, pitch -0.57 of -0.15, fov 68 of +16, belt 0.94 of 0.94 up, lens 1.38 up, 0.42 off
   476 room at -0.2/0.0/0.9 yaw 1223 R arm 0.58 of 0.93 hips 0.16/-0.82 own 0.0 mix 0.0, pitch -0.20 of -0.15, fov 69 of +17, belt 0.97 of 0.95 up, lens 1.45 up, 0.64 off
LENS home by hand: 3149 ticks, ROOM 97 %, OUT 0 %, between 3.2 %, cut above the hips 0.1 %, 0 changes; nearest wall before the lens 0.12 m, nearer than 0.8 m 2.3 %; in or behind a wall 0 ticks ; people half gone 0 ticks, more than one gone 0; he is not there and a wall is all the picture 0 ticks; "forward" at most 0.0 degrees beside the middle
NOTES home by hand: 375 between at -0.4/0.1/2.7 yaw 314 R arm 0.49 of 0.41 hips 0.00/0.00 own 0.0 mix 0.0, pitch -0.25 of -0.15, fov 65 of +13, belt 0.95 of 0.95 up, lens 1.40 up, 0.57 off
   382 room at -0.4/0.1/2.6 yaw 346 R arm 0.71 of 2.93 hips -0.15/-0.85 own 0.0 mix 0.0, pitch -0.58 of -0.15, fov 67 of +15, belt 0.96 of 0.95 up, lens 1.86 up, 0.88 off
   389 cut at -0.2/0.3/2.3 yaw 358 R arm 0.71 of 1.63 hips -0.16/-1.06 own 0.0 mix 0.0, pitch -0.39 of -0.15, fov 68 of +16, belt 0.79 of 0.94 up, lens 1.61 up, 0.79 off
   391 room at -0.2/0.3/2.2 yaw 363 R arm 0.71 of 1.48 hips -0.17/-0.99 own 0.0 mix 0.0, pitch -0.27 of -0.15, fov 69 of +17, belt 0.84 of 0.92 up, lens 1.53 up, 0.75 off
   891 between at -0.2/0.0/1.0 yaw 169 R arm 0.47 of 0.28 hips 0.00/0.00 own 0.0 mix 0.0, pitch -0.28 of -0.15, fov 67 of +15, belt 0.96 of 0.95 up, lens 1.41 up, 0.56 off
   896 room at -0.2/0.0/1.2 yaw 164 R arm 0.57 of 1.05 hips 0.17/-0.89 own 0.0 mix 0.0, pitch -0.19 of -0.15, fov 68 of +16, belt 0.93 of 0.95 up, lens 1.42 up, 0.63 off
   1256 between at 0.3/0.0/-0.8 yaw 74 R arm 0.49 of 0.74 hips 0.00/0.00 own 0.0 mix 0.0, pitch -0.27 of -0.15, fov 67 of +15, belt 0.96 of 0.96 up, lens 1.43 up, 0.61 off
   1280 room at 0.3/0.0/-0.8 yaw 78 R arm 0.76 of 1.27 hips 0.34/-0.81 own 0.0 mix 0.0, pitch -0.09 of -0.15, fov 70 of +18, belt 0.96 of 0.96 up, lens 1.46 up, 0.76 off
   1291 between at 0.3/0.0/-0.8 yaw 89 R arm 0.46 of 0.39 hips 0.00/0.00 own 0.0 mix 0.0, pitch -0.35 of -0.15, fov 70 of +18, belt 0.96 of 0.96 up, lens 1.47 up, 0.59 off
   1300 room at 0.3/0.0/-0.8 yaw 134 R arm 0.63 of 1.28 hips 0.24/-0.83 own 0.0 mix 0.0, pitch -0.59 of -0.15, fov 70 of +18, belt 0.96 of 0.96 up, lens 1.81 up, 0.82 off
   1304 between at 0.3/0.0/-0.8 yaw 143 R arm 0.48 of 0.20 hips 0.00/0.00 own 0.0 mix 0.0, pitch -0.64 of -0.15, fov 70 of +18, belt 0.96 of 0.96 up, lens 1.70 up, 0.69 off
   1306 room at 0.3/0.0/-0.8 yaw 145 R arm 0.76 of 4.00 hips 0.21/-0.85 own 0.0 mix 0.0, pitch -0.68 of -0.15, fov 70 of +18, belt 0.96 of 0.96 up, lens 2.00 up, 0.95 off
   1468 between at -0.2/0.0/1.0 yaw -191 R arm 0.46 of 0.27 hips 0.00/0.00 own 0.0 mix 0.0, pitch -0.28 of -0.15, fov 69 of +17, belt 0.97 of 0.96 up, lens 1.42 up, 0.55 off
   1473 room at -0.2/0.0/1.2 yaw -197 R arm 0.59 of 1.05 hips 0.17/-0.87 own 0.0 mix 0.0, pitch -0.17 of -0.15, fov 70 of +18, belt 0.96 of 0.96 up, lens 1.45 up, 0.64 off
   1676 between at -2.4/0.0/2.9 yaw -94 R arm 0.51 of 0.44 hips 0.00/0.00 own 0.0 mix 0.0, pitch -0.33 of -0.15, fov 67 of +15, belt 0.96 of 0.96 up, lens 1.49 up, 0.61 off
   1683 room at -2.4/0.0/2.9 yaw -64 R arm 1.00 of 4.00 hips 0.13/-0.86 own 0.0 mix 0.0, pitch -0.52 of -0.15, fov 68 of +16, belt 0.96 of 0.96 up, lens 2.09 up, 1.12 off
   1782 between at -2.4/0.0/2.9 yaw -98 R arm 0.53 of 0.44 hips 0.00/0.00 own 0.0 mix 0.0, pitch -0.33 of -0.15, fov 64 of +12, belt 0.96 of 0.96 up, lens 1.49 up, 0.63 off
   1788 room at -2.3/0.0/2.9 yaw -75 R arm 0.97 of 4.00 hips 0.15/-0.87 own 0.0 mix 0.0, pitch -0.55 of -0.15, fov 66 of +14, belt 0.94 of 0.96 up, lens 2.06 up, 1.11 off
   2297 between at -0.2/0.0/-0.0 yaw 42 R arm 0.40 of 1.69 hips 0.00/0.00 own 0.0 mix 0.0, pitch -0.42 of -0.15, fov 59 of +7, belt 0.95 of 0.95 up, lens 1.40 up, 0.56 off
   2300 room at -0.2/0.0/-0.1 yaw 53 R arm 0.55 of 1.53 hips 0.16/-0.85 own 0.0 mix 0.0, pitch -0.26 of -0.15, fov 61 of +9, belt 0.94 of 0.95 up, lens 1.42 up, 0.65 off
   2311 between at -0.5/0.0/-0.3 yaw 41 R arm 0.55 of 2.54 hips 0.00/0.00 own 0.0 mix 0.0, pitch -0.22 of -0.15, fov 67 of +15, belt 0.96 of 0.95 up, lens 1.43 up, 0.62 off
   2312 room at -0.5/0.0/-0.3 yaw 36 R arm 0.75 of 2.47 hips 0.19/-0.85 own 0.0 mix 0.0, pitch -0.09 of -0.15, fov 67 of +15, belt 0.96 of 0.95 up, lens 1.46 up, 0.76 off
   2844 between at -0.2/0.0/0.8 yaw 158 R arm 0.40 of 1.76 hips 0.00/0.00 own 0.0 mix 0.0, pitch -0.40 of -0.15, fov 62 of +10, belt 0.97 of 0.97 up, lens 1.42 up, 0.53 off
   2851 room at -0.2/0.0/0.8 yaw 122 R arm 0.57 of 0.90 hips 0.20/-0.83 own 0.0 mix 0.0, pitch -0.21 of -0.15, fov 65 of +13, belt 0.97 of 0.97 up, lens 1.45 up, 0.65 off
   2917 between at -0.2/0.0/-0.0 yaw 42 R arm 0.47 of 0.25 hips 0.00/0.00 own 0.0 mix 0.0, pitch -0.40 of -0.15, fov 60 of +8, belt 0.97 of 0.97 up, lens 1.48 up, 0.62 off
   2925 room at -0.2/0.0/-0.0 yaw 82 R arm 0.57 of 0.80 hips 0.18/-0.85 own 0.0 mix 0.0, pitch -0.22 of -0.15, fov 65 of +13, belt 0.96 of 0.96 up, lens 1.44 up, 0.65 off
   3062 between at -1.1/0.0/0.0 yaw 198 R arm 0.38 of 0.31 hips 0.00/0.00 own 0.0 mix 0.0, pitch -0.41 of -0.15, fov 69 of +17, belt 0.97 of 0.97 up, lens 1.46 up, 0.55 off
   3075 room at -1.1/0.0/0.0 yaw 257 R arm 0.63 of 0.85 hips 0.15/-0.85 own 0.0 mix 0.0, pitch -0.58 of -0.15, fov 70 of +18, belt 0.97 of 0.97 up, lens 1.83 up, 0.83 off
   3121 between at -1.1/0.0/0.0 yaw 179 R arm 0.55 of 0.46 hips 0.00/0.00 own 0.0 mix 0.0, pitch -0.63 of -0.15, fov 68 of +16, belt 0.97 of 0.97 up, lens 1.77 up, 0.78 off
   3125 room at -1.1/0.0/0.0 yaw 159 R arm 0.61 of 1.32 hips -0.15/-0.82 own 0.0 mix 0.0, pitch -0.48 of -0.15, fov 68 of +16, belt 0.97 of 0.97 up, lens 1.73 up, 0.80 off
LENS home: 926 ticks, ROOM 90 %, OUT 0 %, between 9.8 %, cut above the hips 0.0 %, 0 changes; nearest wall before the lens 0.24 m, nearer than 0.8 m 2.1 %; in or behind a wall 0 ticks ; people half gone 0 ticks, more than one gone 0; he is not there and a wall is all the picture 0 ticks; "forward" at most 0.0 degrees beside the middle
NOTES home: 81 between at -1.7/0.1/-0.1 yaw 139 R arm 0.47 of 1.13 hips 0.00/0.00 own 0.0 mix 0.0, pitch -0.32 of -0.15, fov 65 of +13, belt 0.98 of 0.97 up, lens 1.46 up, 0.60 off
   109 room at -1.7/0.1/-0.1 yaw 231 R arm 0.71 of 1.57 hips 0.06/-0.91 own 0.0 mix 0.0, pitch -0.85 of -0.15, fov 69 of +17, belt 0.97 of 0.97 up, lens 2.06 up, 0.93 off
   217 between at -0.2/0.0/0.9 yaw 527 R arm 0.45 of 0.27 hips 0.00/0.00 own 0.0 mix 0.0, pitch -0.31 of -0.15, fov 66 of +14, belt 0.96 of 0.95 up, lens 1.42 up, 0.56 off
   222 room at -0.2/0.0/1.1 yaw 523 R arm 0.56 of 0.95 hips 0.19/-0.83 own 0.0 mix 0.0, pitch -0.20 of -0.15, fov 67 of +15, belt 0.97 of 0.96 up, lens 1.44 up, 0.63 off
   392 between at -2.8/0.0/2.0 yaw 593 R arm 0.51 of 2.07 hips 0.00/0.00 own 0.0 mix 0.0, pitch -0.23 of -0.15, fov 69 of +17, belt 0.96 of 0.96 up, lens 1.43 up, 0.61 off
   425 room at -2.8/0.0/2.0 yaw 701 R arm 0.57 of 1.25 hips 0.21/-0.84 own 0.0 mix 0.0, pitch -0.19 of -0.15, fov 69 of +17, belt 0.97 of 0.97 up, lens 1.45 up, 0.63 off
   430 between at -2.8/0.0/2.0 yaw 718 R arm 0.47 of 0.28 hips 0.00/0.00 own 0.0 mix 0.0, pitch -0.26 of -0.15, fov 70 of +18, belt 0.97 of 0.97 up, lens 1.43 up, 0.56 off
   433 room at -2.8/0.0/2.0 yaw 728 R arm 0.63 of 1.40 hips 0.21/-0.86 own 0.0 mix 0.0, pitch -0.14 of -0.15, fov 70 of +18, belt 0.97 of 0.97 up, lens 1.45 up, 0.66 off
   448 between at -0.1/0.0/-0.0 yaw 1122 R arm 0.37 of 1.65 hips 0.00/0.00 own 0.0 mix 0.0, pitch -0.45 of -0.15, fov 59 of +7, belt 0.95 of 0.94 up, lens 1.39 up, 0.52 off
   463 room at -0.3/0.0/0.4 yaw 1195 R arm 0.66 of 1.88 hips 0.18/-0.89 own 0.0 mix 0.0, pitch -0.14 of -0.15, fov 67 of +15, belt 0.93 of 0.94 up, lens 1.43 up, 0.70 off
   469 between at -0.2/0.0/0.5 yaw 1213 R arm 0.24 of 2.71 hips 0.00/0.00 own 0.0 mix 0.0, pitch -0.57 of -0.15, fov 68 of +16, belt 0.94 of 0.94 up, lens 1.38 up, 0.42 off
   476 room at -0.2/0.0/0.9 yaw 1223 R arm 0.58 of 0.93 hips 0.16/-0.82 own 0.0 mix 0.0, pitch -0.20 of -0.15, fov 69 of +17, belt 0.97 of 0.95 up, lens 1.45 up, 0.64 off
LENS home by hand: 3149 ticks, ROOM 97 %, OUT 0 %, between 3.2 %, cut above the hips 0.1 %, 0 changes; nearest wall before the lens 0.12 m, nearer than 0.8 m 2.3 %; in or behind a wall 0 ticks ; people half gone 0 ticks, more than one gone 0; he is not there and a wall is all the picture 0 ticks; "forward" at most 0.0 degrees beside the middle
NOTES home by hand: 375 between at -0.4/0.1/2.7 yaw 314 R arm 0.49 of 0.41 hips 0.00/0.00 own 0.0 mix 0.0, pitch -0.25 of -0.15, fov 65 of +13, belt 0.95 of 0.95 up, lens 1.40 up, 0.57 off
   382 room at -0.4/0.1/2.6 yaw 346 R arm 0.71 of 2.93 hips -0.15/-0.85 own 0.0 mix 0.0, pitch -0.58 of -0.15, fov 67 of +15, belt 0.96 of 0.95 up, lens 1.86 up, 0.88 off
   389 cut at -0.2/0.3/2.3 yaw 358 R arm 0.71 of 1.63 hips -0.16/-1.06 own 0.0 mix 0.0, pitch -0.39 of -0.15, fov 68 of +16, belt 0.79 of 0.94 up, lens 1.61 up, 0.79 off
   391 room at -0.2/0.3/2.2 yaw 363 R arm 0.71 of 1.48 hips -0.17/-0.99 own 0.0 mix 0.0, pitch -0.27 of -0.15, fov 69 of +17, belt 0.84 of 0.92 up, lens 1.53 up, 0.75 off
   891 between at -0.2/0.0/1.0 yaw 169 R arm 0.47 of 0.28 hips 0.00/0.00 own 0.0 mix 0.0, pitch -0.28 of -0.15, fov 67 of +15, belt 0.96 of 0.95 up, lens 1.41 up, 0.56 off
   896 room at -0.2/0.0/1.2 yaw 164 R arm 0.57 of 1.05 hips 0.17/-0.89 own 0.0 mix 0.0, pitch -0.19 of -0.15, fov 68 of +16, belt 0.93 of 0.95 up, lens 1.42 up, 0.63 off
   1256 between at 0.3/0.0/-0.8 yaw 74 R arm 0.49 of 0.74 hips 0.00/0.00 own 0.0 mix 0.0, pitch -0.27 of -0.15, fov 67 of +15, belt 0.96 of 0.96 up, lens 1.43 up, 0.61 off
   1280 room at 0.3/0.0/-0.8 yaw 78 R arm 0.76 of 1.27 hips 0.34/-0.81 own 0.0 mix 0.0, pitch -0.09 of -0.15, fov 70 of +18, belt 0.96 of 0.96 up, lens 1.46 up, 0.76 off
   1291 between at 0.3/0.0/-0.8 yaw 89 R arm 0.46 of 0.39 hips 0.00/0.00 own 0.0 mix 0.0, pitch -0.35 of -0.15, fov 70 of +18, belt 0.96 of 0.96 up, lens 1.47 up, 0.59 off
   1300 room at 0.3/0.0/-0.8 yaw 134 R arm 0.63 of 1.28 hips 0.24/-0.83 own 0.0 mix 0.0, pitch -0.59 of -0.15, fov 70 of +18, belt 0.96 of 0.96 up, lens 1.81 up, 0.82 off
   1304 between at 0.3/0.0/-0.8 yaw 143 R arm 0.48 of 0.20 hips 0.00/0.00 own 0.0 mix 0.0, pitch -0.64 of -0.15, fov 70 of +18, belt 0.96 of 0.96 up, lens 1.70 up, 0.69 off
   1306 room at 0.3/0.0/-0.8 yaw 145 R arm 0.76 of 4.00 hips 0.21/-0.85 own 0.0 mix 0.0, pitch -0.68 of -0.15, fov 70 of +18, belt 0.96 of 0.96 up, lens 2.00 up, 0.95 off
   1468 between at -0.2/0.0/1.0 yaw -191 R arm 0.46 of 0.27 hips 0.00/0.00 own 0.0 mix 0.0, pitch -0.28 of -0.15, fov 69 of +17, belt 0.97 of 0.96 up, lens 1.42 up, 0.55 off
   1473 room at -0.2/0.0/1.2 yaw -197 R arm 0.59 of 1.05 hips 0.17/-0.87 own 0.0 mix 0.0, pitch -0.17 of -0.15, fov 70 of +18, belt 0.96 of 0.96 up, lens 1.45 up, 0.64 off
   1676 between at -2.4/0.0/2.9 yaw -94 R arm 0.51 of 0.44 hips 0.00/0.00 own 0.0 mix 0.0, pitch -0.33 of -0.15, fov 67 of +15, belt 0.96 of 0.96 up, lens 1.49 up, 0.61 off
   1683 room at -2.4/0.0/2.9 yaw -64 R arm 1.00 of 4.00 hips 0.13/-0.86 own 0.0 mix 0.0, pitch -0.52 of -0.15, fov 68 of +16, belt 0.96 of 0.96 up, lens 2.09 up, 1.12 off
   1782 between at -2.4/0.0/2.9 yaw -98 R arm 0.53 of 0.44 hips 0.00/0.00 own 0.0 mix 0.0, pitch -0.33 of -0.15, fov 64 of +12, belt 0.96 of 0.96 up, lens 1.49 up, 0.63 off
   1788 room at -2.3/0.0/2.9 yaw -75 R arm 0.97 of 4.00 hips 0.15/-0.87 own 0.0 mix 0.0, pitch -0.55 of -0.15, fov 66 of +14, belt 0.94 of 0.96 up, lens 2.06 up, 1.11 off
   2297 between at -0.2/0.0/-0.0 yaw 42 R arm 0.40 of 1.69 hips 0.00/0.00 own 0.0 mix 0.0, pitch -0.42 of -0.15, fov 59 of +7, belt 0.95 of 0.95 up, lens 1.40 up, 0.56 off
   2300 room at -0.2/0.0/-0.1 yaw 53 R arm 0.55 of 1.53 hips 0.16/-0.85 own 0.0 mix 0.0, pitch -0.26 of -0.15, fov 61 of +9, belt 0.94 of 0.95 up, lens 1.42 up, 0.65 off
   2311 between at -0.5/0.0/-0.3 yaw 41 R arm 0.55 of 2.54 hips 0.00/0.00 own 0.0 mix 0.0, pitch -0.22 of -0.15, fov 67 of +15, belt 0.96 of 0.95 up, lens 1.43 up, 0.62 off
   2312 room at -0.5/0.0/-0.3 yaw 36 R arm 0.75 of 2.47 hips 0.19/-0.85 own 0.0 mix 0.0, pitch -0.09 of -0.15, fov 67 of +15, belt 0.96 of 0.95 up, lens 1.46 up, 0.76 off
   2844 between at -0.2/0.0/0.8 yaw 158 R arm 0.40 of 1.76 hips 0.00/0.00 own 0.0 mix 0.0, pitch -0.40 of -0.15, fov 62 of +10, belt 0.97 of 0.97 up, lens 1.42 up, 0.53 off
   2851 room at -0.2/0.0/0.8 yaw 122 R arm 0.57 of 0.90 hips 0.20/-0.83 own 0.0 mix 0.0, pitch -0.21 of -0.15, fov 65 of +13, belt 0.97 of 0.97 up, lens 1.45 up, 0.65 off
   2917 between at -0.2/0.0/-0.0 yaw 42 R arm 0.47 of 0.25 hips 0.00/0.00 own 0.0 mix 0.0, pitch -0.40 of -0.15, fov 60 of +8, belt 0.97 of 0.97 up, lens 1.48 up, 0.62 off
   2925 room at -0.2/0.0/-0.0 yaw 82 R arm 0.57 of 0.80 hips 0.18/-0.85 own 0.0 mix 0.0, pitch -0.22 of -0.15, fov 65 of +13, belt 0.96 of 0.96 up, lens 1.44 up, 0.65 off
   3062 between at -1.1/0.0/0.0 yaw 198 R arm 0.38 of 0.31 hips 0.00/0.00 own 0.0 mix 0.0, pitch -0.41 of -0.15, fov 69 of +17, belt 0.97 of 0.97 up, lens 1.46 up, 0.55 off
   3075 room at -1.1/0.0/0.0 yaw 257 R arm 0.63 of 0.85 hips 0.15/-0.85 own 0.0 mix 0.0, pitch -0.58 of -0.15, fov 70 of +18, belt 0.97 of 0.97 up, lens 1.83 up, 0.83 off
   3121 between at -1.1/0.0/0.0 yaw 179 R arm 0.55 of 0.46 hips 0.00/0.00 own 0.0 mix 0.0, pitch -0.63 of -0.15, fov 68 of +16, belt 0.97 of 0.97 up, lens 1.77 up, 0.78 off
   3125 room at -1.1/0.0/0.0 yaw 159 R arm 0.61 of 1.32 hips -0.15/-0.82 own 0.0 mix 0.0, pitch -0.48 of -0.15, fov 68 of +16, belt 0.97 of 0.97 up, lens 1.73 up, 0.80 off
  [FAIL] HOME home :: forward 0.0 off, 926 ticks, own eyes 0, between 91, blind 0, bare 19, wall 0, cut 0, changes 0, wall at
  [FAIL] HOME home by hand :: forward 0.0 off, 3149 ticks, own eyes 0, between 101, blind 0, bare 74, wall 0, cut 2, changes 0, wall at
```

## Red
- `probe_home_lens` rc 1, 140 s, 0 SCRIPT ERROR, peak 5116 MB, 1 beside at start
    - [FAIL] home T0085 -1.7/0.1/-0.1 yaw 153 :: room arm 0.32 of 0.24 hid true side -1.0>-1 wide 0.1 raise 0.10>0.35 hall 0.0 narrow 0.0 beside 0.1 mix 0.0 own 0.0; free back 0.36 r 0.39 l 2.92 ahead 0.75 up 1.48, head 1.33 lens 1.46 up
    - [FAIL] home T0090 -1.7/0.1/-0.1 yaw 169 :: room arm 0.25 of 0.25 hid true side -1.0>-1 wide 0.0 raise 0.60>0.70 hall 0.0 narrow 0.0 beside 0.0 mix 0.0 own 0.0; free back 0.32 r 0.35 l 2.58 ahead 3.69 up 1.48, head 1.32 lens 1.55 up
    - [FAIL] home T0095 -1.7/0.1/-0.1 yaw 185 :: room arm 0.32 of 0.42 hid true side -1.0>-1 wide 0.0 raise 1.10>1.20 hall 0.0 narrow 0.0 beside 0.0 mix 0.0 own 0.0; free back 0.32 r 0.35 l 4.00 ahead 3.32 up 1.48, head 1.32 lens 1.67 up
    - [FAIL] home T0100 -1.7/0.1/-0.1 yaw 202 :: room arm 0.46 of 0.62 hid true side -1.0>-1 wide 0.0 raise 1.20>1.20 hall 0.0 narrow 0.0 beside 0.1 mix 0.0 own 0.0; free back 0.34 r 0.37 l 2.79 ahead 3.90 up 1.48, head 1.32 lens 1.82 up
    - [FAIL] home T0105 -1.7/0.1/-0.1 yaw 218 :: room arm 0.53 of 0.65 hid true side -0.8>-1 wide 0.0 raise 1.20>1.20 hall 0.0 narrow 0.2 beside 0.3 mix 0.0 own 0.0; free back 0.40 r 0.44 l 0.51 ahead 3.96 up 1.48, head 1.32 lens 1.88 up
    - [FAIL] home T0220 -0.2/0.0/1.0 yaw 524 :: room arm 0.47 of 0.66 hid true side -1.0>-1 wide 0.0 raise 0.00>0.00 hall 0.0 narrow 0.0 beside 0.0 mix 0.0 own 0.0; free back 2.66 r 2.00 l 1.05 ahead 2.14 up 1.60, head 1.33 lens 1.43 up
    - [FAIL] home T0395 -2.8/0.0/2.0 yaw 603 :: room arm 0.44 of 1.19 hid true side -1.0>-1 wide 0.0 raise 0.00>0.00 hall 0.0 narrow 0.0 beside 0.0 mix 0.0 own 0.0; free back 0.50 r 0.81 l 1.24 ahead 2.86 up 1.61, head 1.32 lens 1.42 up
    - [FAIL] home T0400 -2.8/0.0/2.0 yaw 620 :: room arm 0.34 of 0.30 hid true side -1.0>-1 wide 0.1 raise 0.20>0.70 hall 0.0 narrow 0.0 beside 0.0 mix 0.0 own 0.0; free back 0.45 r 1.43 l 1.87 ahead 3.55 up 1.61, head 1.32 lens 1.48 up
    - [FAIL] home T0405 -2.8/0.0/2.0 yaw 636 :: room arm 0.50 of 4.00 hid true side -1.0>-1 wide 0.0 raise 0.70>0.70 hall 0.0 narrow 0.0 beside 0.0 mix 0.0 own 0.0; free back 0.45 r 1.54 l 1.85 ahead 3.58 up 1.61, head 1.32 lens 1.73 up
    - [FAIL] home T0410 -2.8/0.0/2.0 yaw 652 :: room arm 0.50 of 4.00 hid true side -1.0>-1 wide 0.0 raise 0.70>0.70 hall 0.0 narrow 0.0 beside 0.0 mix 0.0 own 0.0; free back 0.48 r 1.65 l 1.16 ahead 3.85 up 1.61, head 1.32 lens 1.73 up
    - [FAIL] home T0415 -2.8/0.0/2.0 yaw 669 :: room arm 0.53 of 4.00 hid true side -1.0>-1 wide 0.0 raise 0.70>0.70 hall 0.0 narrow 0.0 beside 0.0 mix 0.0 own 0.0; free back 0.57 r 1.59 l 0.71 ahead 4.00 up 1.61, head 1.32 lens 1.76 up
    - [FAIL] home T0420 -2.8/0.0/2.0 yaw 685 :: room arm 0.52 of 1.25 hid true side -1.0>-1 wide 0.0 raise 0.40>0.00 hall 0.0 narrow 0.0 beside 0.0 mix 0.0 own 0.0; free back 0.78 r 2.01 l 0.54 ahead 0.97 up 1.61, head 1.32 lens 1.63 up
    - [FAIL] home T0430 -2.8/0.0/2.0 yaw 718 :: room arm 0.47 of 0.28 hid true side -1.0>-1 wide 0.0 raise 0.00>0.00 hall 0.0 narrow 0.0 beside 0.2 mix 0.0 own 0.0; free back 1.53 r 3.31 l 0.44 ahead 1.85 up 1.61, head 1.32 lens 1.43 up
    - [FAIL] home T0450 -0.1/0.0/0.0 yaw 1135 :: room arm 0.38 of 1.32 hid true side -1.0>-1 wide 0.0 raise 0.00>0.00 hall 0.0 narrow 0.0 beside 0.0 mix 0.0 own 0.0; free back 0.59 r 1.69 l 4.00 ahead 1.33 up 1.62, head 1.31 lens 1.40 up
    - [FAIL] home T0455 -0.2/0.0/0.2 yaw 1160 :: room arm 0.38 of 0.21 hid true side -1.0>-1 wide 0.0 raise 0.00>0.00 hall 0.0 narrow 0.0 beside 0.0 mix 0.0 own 0.0; free back 4.00 r 1.69 l 3.01 ahead 1.92 up 1.62, head 1.31 lens 1.41 up
    - [FAIL] home T0460 -0.3/0.0/0.3 yaw 1184 :: room arm 0.31 of 0.45 hid true side -1.0>-1 wide 0.0 raise 0.00>0.00 hall 0.0 narrow 0.0 beside 0.2 mix 0.0 own 0.0; free back 4.00 r 1.87 l 3.22 ahead 1.89 up 1.64, head 1.29 lens 1.39 up
    - [FAIL] home T0470 -0.2/0.2/0.7 yaw 1215 :: room arm 0.33 of 1.12 hid true side -1.0>-1 wide 0.0 raise 0.00>0.00 hall 0.0 narrow 0.0 beside 0.0 mix 0.0 own 0.0; free back 0.40 r 1.64 l 1.44 ahead 3.93 up 1.59, head 1.17 lens 1.22 up
    - [FAIL] home T0475 -0.2/0.0/0.9 yaw 1222 :: room arm 0.54 of 0.89 hid true side -0.9>-1 wide 0.0 raise 0.00>0.00 hall 0.0 narrow 0.0 beside 0.2 mix 0.0 own 0.0; free back 0.54 r 2.13 l 1.28 ahead 3.33 up 1.60, head 1.33 lens 1.44 up
    - [FAIL] home by hand T0025 0.0/0.0/0.0 yaw 116 :: room arm 0.72 of 0.46 hid false side 1.0>1 wide 0.0 raise 0.00>0.00 hall 0.0 narrow 0.0 beside 0.0 mix 0.0 own 0.0; free back 0.88 r 1.45 l 0.42 ahead 2.39 up 1.62, head 1.32 lens 1.46 up
    - [FAIL] home by hand T0375 -0.4/0.1/2.7 yaw 314 :: room arm 0.49 of 0.41 hid true side 0.9>1 wide 0.0 raise 0.00>0.00 hall 0.0 narrow 0.0 beside 0.2 mix 0.0 own 0.0; free back 0.63 r 1.13 l 2.44 ahead 1.72 up 1.56, head 1.31 lens 1.40 up
    - [FAIL] home by hand T0380 -0.4/0.1/2.7 yaw 340 :: room arm 0.40 of 0.51 hid true side 1.0>1 wide 0.1 raise 0.50>0.70 hall 0.0 narrow 0.0 beside 0.1 mix 0.0 own 0.0; free back 0.64 r 1.03 l 2.97 ahead 2.36 up 1.55, head 1.31 lens 1.58 up
    - [FAIL] home by hand T0775 0.0/0.1/2.6 yaw 354 :: room arm 0.60 of 0.56 hid false side -1.0>-1 wide 0.0 raise 0.00>0.00 hall 0.0 narrow 0.0 beside 0.1 mix 0.0 own 0.0; free back 0.96 r 0.53 l 3.25 ahead 2.12 up 1.54, head 1.33 lens 1.45 up
    - [FAIL] home by hand T0895 -0.2/0.0/1.2 yaw 165 :: room arm 0.51 of 0.67 hid true side -1.0>-1 wide 0.0 raise 0.00>0.00 hall 0.0 narrow 0.0 beside 0.0 mix 0.0 own 0.0; free back 2.80 r 1.99 l 1.06 ahead 1.92 up 1.64, head 1.29 lens 1.42 up
    - [FAIL] home by hand T1260 0.3/0.0/-0.8 yaw 77 :: room arm 0.50 of 0.77 hid true side -1.0>-1 wide 0.2 raise 0.40>0.70 hall 0.0 narrow 0.0 beside 0.1 mix 0.0 own 0.0; free back 0.42 r 0.70 l 4.00 ahead 1.57 up 1.61, head 1.32 lens 1.62 up
    - [FAIL] home by hand T1265 0.3/0.0/-0.8 yaw 78 :: room arm 0.50 of 0.77 hid true side -1.0>-1 wide 0.4 raise 0.15>0.00 hall 0.0 narrow 0.0 beside 0.0 mix 0.0 own 0.0; free back 0.42 r 0.70 l 4.00 ahead 1.56 up 1.61, head 1.32 lens 1.50 up
    - [FAIL] home by hand T1270 0.3/0.0/-0.8 yaw 78 :: room arm 0.48 of 0.75 hid true side -1.0>-1 wide 0.7 raise 0.00>0.00 hall 0.0 narrow 0.0 beside 0.0 mix 0.0 own 0.0; free back 0.42 r 0.70 l 4.00 ahead 1.56 up 1.61, head 1.32 lens 1.43 up
    - [FAIL] home by hand T1275 0.3/0.0/-0.8 yaw 78 :: room arm 0.50 of 0.76 hid true side -1.0>-1 wide 1.0 raise 0.00>0.00 hall 0.0 narrow 0.0 beside 0.0 mix 0.0 own 0.0; free back 0.42 r 0.70 l 4.00 ahead 1.56 up 1.61, head 1.32 lens 1.43 up
    - [FAIL] home by hand T1295 0.3/0.0/-0.8 yaw 109 :: room arm 0.31 of 0.40 hid true side -1.0>-1 wide 0.8 raise 0.50>0.70 hall 0.0 narrow 0.0 beside 0.1 mix 0.0 own 0.0; free back 0.56 r 0.72 l 1.27 ahead 2.55 up 1.61, head 1.32 lens 1.54 up
    - [FAIL] home by hand T1305 0.3/0.0/-0.8 yaw 144 :: room arm 0.39 of 0.19 hid true side -0.9>-1 wide 0.5 raise 0.80>1.00 hall 0.0 narrow 0.0 beside 0.2 mix 0.0 own 0.0; free back 0.83 r 0.83 l 0.65 ahead 4.00 up 1.61, head 1.32 lens 1.66 up
    - [FAIL] home by hand T1405 0.4/0.0/-0.8 yaw -162 :: room arm 0.61 of 0.59 hid false side -0.9>-1 wide 0.0 raise 0.00>0.00 hall 0.0 narrow 0.0 beside 0.7 mix 0.0 own 0.0; free back 0.73 r 2.55 l 0.54 ahead 1.24 up 1.61, head 1.32 lens 1.45 up
    - [FAIL] home by hand T1470 -0.2/0.0/1.1 yaw -193 :: room arm 0.47 of 0.56 hid true side -1.0>-1 wide 0.0 raise 0.00>0.00 hall 0.0 narrow 0.0 beside 0.0 mix 0.0 own 0.0; free back 2.67 r 2.00 l 1.01 ahead 2.07 up 1.60, head 1.33 lens 1.43 up
    - [FAIL] home by hand T1680 -2.4/0.0/2.9 yaw -74 :: room arm 0.49 of 1.06 hid true side -1.0>-1 wide 0.0 raise 0.50>0.70 hall 0.0 narrow 0.0 beside 0.0 mix 0.0 own 0.0; free back 0.68 r 0.66 l 2.54 ahead 3.43 up 1.61, head 1.32 lens 1.65 up
    - [FAIL] home by hand T1785 -2.4/0.0/2.9 yaw -83 :: room arm 0.52 of 0.72 hid true side -1.0>-1 wide 0.0 raise 0.40>0.70 hall 0.0 narrow 0.0 beside 0.0 mix 0.0 own 0.0; free back 0.71 r 0.59 l 2.80 ahead 3.19 up 1.62, head 1.31 lens 1.62 up
    - [FAIL] home by hand T2220 0.0/0.1/2.6 yaw -9 :: room arm 0.61 of 0.53 hid false side -1.0>-1 wide 0.0 raise 0.00>0.00 hall 0.0 narrow 0.0 beside 0.1 mix 0.0 own 0.0; free back 0.76 r 0.51 l 3.29 ahead 2.18 up 1.54, head 1.32 lens 1.45 up
    - [FAIL] home by hand T2295 -0.1/0.0/-0.0 yaw 32 :: room arm 1.68 of 0.54 hid false side -1.0>-1 wide 0.0 raise 0.00>0.00 hall 0.0 narrow 0.0 beside 0.0 mix 0.0 own 0.0; free back 0.48 r 1.16 l 2.30 ahead 1.51 up 1.62, head 1.30 lens 1.57 up
    - [FAIL] home by hand T2450 -0.7/0.0/-0.8 yaw 159 :: room arm 0.68 of 0.48 hid false side -1.0>-1 wide 0.1 raise 0.10>0.35 hall 0.0 narrow 0.0 beside 0.0 mix 0.0 own 0.0; free back 0.50 r 0.54 l 4.00 ahead 4.00 up 1.61, head 1.32 lens 1.52 up
    - [FAIL] home by hand T2845 -0.2/0.0/0.8 yaw 153 :: room arm 0.41 of 0.61 hid true side -1.0>-1 wide 0.0 raise 0.00>0.00 hall 0.0 narrow 0.0 beside 0.1 mix 0.0 own 0.0; free back 2.06 r 2.11 l 1.19 ahead 2.61 up 1.61, head 1.32 lens 1.43 up
    - [FAIL] home by hand T2850 -0.2/0.0/0.8 yaw 127 :: room arm 0.53 of 0.58 hid true side -1.0>-1 wide 0.0 raise 0.00>0.00 hall 0.0 narrow 0.0 beside 0.0 mix 0.0 own 0.0; free back 0.59 r 1.55 l 1.59 ahead 3.62 up 1.61, head 1.32 lens 1.44 up
    - [FAIL] home by hand T2920 -0.2/0.0/-0.0 yaw 57 :: room arm 0.50 of 1.48 hid true side -1.0>-1 wide 0.0 raise 0.00>0.00 hall 0.0 narrow 0.0 beside 0.1 mix 0.0 own 0.0; free back 0.80 r 1.71 l 4.00 ahead 1.25 up 1.61, head 1.32 lens 1.44 up
    - [FAIL] home by hand T3065 -1.1/0.0/0.0 yaw 214 :: room arm 0.35 of 0.35 hid true side -1.0>-1 wide 0.0 raise 0.40>1.20 hall 0.0 narrow 0.0 beside 0.0 mix 0.0 own 0.0; free back 0.59 r 1.15 l 2.38 ahead 3.44 up 1.61, head 1.32 lens 1.55 up
- `test_tall_foe_in_hall` rc 2, 34 s, 0 SCRIPT ERROR, peak 3646 MB, 1 beside at start
    - [FAIL] TF2 :: a host without one: 30 of 1238 ticks, at most 0.17 s on end ({ "soles": (0.12, -1.07), "he is not in it": (0.0, 0.55) })
    - [FAIL] TF2 :: a host with its own view: 43 of 1238 ticks, at most 0.22 s on end ({ "he is not in it": (0.0, 0.55) })

## Green
| suite | commit | verdict | s | peak GB | orphan or leak lines |
|---|---|---|---|---|---|
| test_actor_fade_and_stick | 1a12eb20e | pass | 34 | 3.6 | 0 |
| test_hero_framing | 1a12eb20e | pass | 2 | 0.0 | 0 |
| test_lock_choice | 1a12eb20e | pass | 32 | 3.6 | 0 |
