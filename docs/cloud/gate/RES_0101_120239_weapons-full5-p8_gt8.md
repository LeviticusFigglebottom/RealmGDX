# Result 0101_120239_weapons-full5-p8_gt8 (part, 3 to come, 12:29 UTC, by GT8)
- branch: claude/prod-weapons-lens-0702@081c7f1d; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | verdict | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|---|
| test_big_foe_camera | PASS | 0 | 77 | 0 | 0 |
| test_lock_choice | PASS | 0 | 46 | 0 | 0 |
| test_room_lens | PASS | 0 | 403 | 0 | 0 |
| test_room_lens_places | **FAIL** | 2 | 413 | 0 | 1 |
| test_tall_foe_in_hall | **FAIL** | 1 | 54 | 0 | 0 |

**test_big_foe_camera** (rc=0, 77 s)
```
```

**test_lock_choice** (rc=0, 46 s)
```
```

**test_room_lens** (rc=0, 403 s)
```
```

**test_room_lens_places** (rc=2, 413 s)
```
  [FAIL] RP2 :: delve: 8 changes, his own eyes 4 % 1103 out at -33.6/0.0/-3.2 yaw 79 O arm 0.78 of 1.93 hips 0.00/0.00 own 1.0 mix 0.0, pitch -0.15 of -0.15, fov 62 of +14, belt 0.89 of 0.87 up, lens 1.44 up, 0.16 off | 1510 out at -32.4/0.0/-0.3 yaw 180 O arm 1.31 of 1.90 hips 0.00/0.00 own 1.0 mix 0.0, pitch -0.15 of -0.15, fov 62 of +11, belt 0.86 of 0.88 up, lens 1.38 up, 0.20 off | 1560 out at -31.2/0.0/-0.0 yaw 254 O arm 0.89 of 1.90 hips 0.00/0.00 own 1.0 mix 0.0, pitch -0.15 of -0.15, fov 62 of +11, belt 0.87 of 0.88 up, lens 1.42 up, 0.08 off | 3722 out at -34.2/0.0/-3.1 yaw 638 O arm 0.12 of 0.58 hips 0.00/0.00 own 1.0 mix 0.0, pitch -0.15 of -0.15, fov 62 of +17, belt 0.92 of 0.90 up, lens 1.47 up, 0.17 off
  [FAIL] RP8 :: the Flagon, between the settle and the window: he is not to be seen on 1 of 12 looks: yaw 760 20 ticks at his head arm 0.44 of 2.83 raise 0.00 | he stood 0.20 m from there, room 2.5
(tail)
  [PASS] RP7 :: delve: forward goes 0.9 degrees beside the middle of the picture 
  [PASS] RP4 :: delve: in or behind a wall in 0 ticks  
  [PASS] RP5 :: delve: somebody half gone in 0 ticks, more than one gone in 0 (people by: 0) 
  [FAIL] RP8 :: the Flagon, between the settle and the window: he is not to be seen on 1 of 12 looks: yaw 760 20 ticks at his head arm 0.44 of 2.83 raise 0.00 | he stood 0.20 m from there, room 2.5
  [PASS] RP8 :: the Flagon, behind the settle: he is not to be seen on 0 of 12 looks: he stood 0.01 m from there, room 3.6
ROOM LENS PLACES: 2 failed
WARNING: 2 ObjectDB instances were leaked at exit (run with `--verbose` for details).
   at: cleanup (core/object/object.cpp:2609)
```

**test_tall_foe_in_hall** (rc=1, 54 s)
```
  [FAIL] TF1 :: a host without one: 1 of 24 not whole: corner, 3.0 m, 2.1 tall: { "his crest": (-1.06, 0.52) } (arm 1.9, lens 2.8 up, pitch -0.66, fov 61, tight true)
(tail)
       back to the side wall, 3.0 m, 2.1 tall: both whole (arm 3.1, lens 2.8 up, pitch -0.34, fov 61, tight true)
       back to the side wall, 3.0 m, 2.5 tall: { "his crest": (-0.64, 1.07) } (arm 0.7, lens 3.1 up, pitch -0.76, fov 62, tight true)
       corner, 1.5 m, 2.1 tall: { "soles": (0.26, -1.04), "his soles": (-0.4, -1.36) } (arm 2.4, lens 2.7 up, pitch -0.33, fov 61, tight true)
       corner, 1.5 m, 2.5 tall: both whole (arm 0.7, lens 3.1 up, pitch -0.76, fov 61, tight true)
       corner, 3.0 m, 2.1 tall: { "soles": (0.43, -1.14), "his soles": (-0.78, -1.28), "his crest": (-1.05, -0.01) } (arm 2.4, lens 2.8 up, pitch -0.34, fov 61, tight true)
       corner, 3.0 m, 2.5 tall: { "his crest": (-1.53, 0.71) } (arm 0.9, lens 3.2 up, pitch -0.82, fov 61, tight true)
  [PASS] TF4 :: planted: 16 of 24 not whole
TALL FOE IN HALL: 7 checks, 1 failed
```

**Taken by GT8, 12:13 UTC: test_room_lens, test_room_lens_places, test_tall_foe_in_hall, test_big_foe_camera, test_wall_camera, test_tight_camera, test_whole_or_gone, test_lock_choice.** What is not named here is free.

**test_room_lens on 081c7f1d: green (403 s), without a script error; this is its first true verdict of this version** (on 3f0d66a2 its helper file did not parse). big_foe_camera and lock_choice: green.

**test_tall_foe_in_hall on 081c7f1d: one row red, TF1 for the host without a view of its own:** one place of 24, the corner at 3.0 m with a foe 2.1 m tall, his crest 6 % past the side of the picture (30 % on 3f0d66a2). The host with its own view is whole in all 24 (13 % past on 3f0d66a2).

**test_room_lens_places on 081c7f1d: 36 of 38 rows green, two red.** First whole run of this version of the lens (on 3f0d66a2 the suite did not parse).

- **RP2, the delve:** the picture changes 8 times between him and his own eyes (5 allowed); his own eyes 4 % of the ticks (5 allowed). Cottage, home and the Flagon: 0; the home by hand: 2.
- **RP8, the Flagon, between the settle and the window:** on 1 of 12 looks (yaw 760) he is not to be seen; he stood 0.20 m from the wanted spot. Behind the settle: seen on all 12.

On cf0649ba (GT7, 10:18 request, another branch, without the rule of this morning for big foes) the suite was green.

