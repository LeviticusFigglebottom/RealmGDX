# Result 0101_131416_weapons-full9-p8_gt8 (FINAL, 13:54 UTC, by GT8)
- branch: claude/prod-weapons-lens-0814@1f1cbbd1; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | verdict | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|---|
| test_room_lens | PASS | 0 | 399 | 0 | 0 |
| test_room_lens_places | **FAIL** | 2 | 356 | 0 | 1 |
| test_tall_foe_in_hall | **FAIL** | 1 | 57 | 0 | 0 |

**test_room_lens** (rc=0, 399 s)
```
```

**test_room_lens_places** (rc=2, 356 s)
```
  [FAIL] RP2 :: delve: 7 changes, his own eyes 8 % 1092 out at -33.4/0.0/-3.3 yaw 80 O arm 1.52 of 1.92 hips 0.00/0.00 own 1.0 mix 0.0, pitch -0.15 of -0.15, fov 62 of +14, belt 0.90 of 0.89 up, lens 1.44 up, 0.16 off | 1324 out at -34.2/0.0/-3.2 yaw 404 O arm 0.30 of 2.13 hips 0.00/0.00 own 1.0 mix 0.0, pitch -0.15 of -0.15, fov 62 of +15, belt 0.90 of 0.89 up, lens 1.42 up, 0.15 off | 1522 out at -31.6/0.0/-0.0 yaw 271 O arm 0.91 of 0.99 hips 0.00/0.00 own 1.0 mix 0.0, pitch -0.15 of -0.15, fov 62 of +16, belt 0.90 of 0.87 up, lens 1.44 up, 0.09 off | 3710 out at -34.2/0.0/-3.1 yaw 268 O arm 0.11 of 0.95 hips 0.00/0.00 own 1.0 mix 0.0, pitch -0.15 of -0.15, fov 62 of +16, belt 0.90 of 0.89 up, lens 1.44 up, 0.16 off
  [FAIL] RP6 :: delve: his own eyes 8 %, and a wall all the picture in 0 ticks 1092 out at -33.4/0.0/-3.3 yaw 80 O arm 1.52 of 1.92 hips 0.00/0.00 own 1.0 mix 0.0, pitch -0.15 of -0.15, fov 62 of +14, belt 0.90 of 0.89 up, lens 1.44 up, 0.16 off | 1324 out at -34.2/0.0/-3.2 yaw 404 O arm 0.30 of 2.13 hips 0.00/0.00 own 1.0 mix 0.0, pitch -0.15 of -0.15, fov 62 of +15, belt 0.90 of 0.89 up, lens 1.42 up, 0.15 off | 1522 out at -31.6/0.0/-0.0 yaw 271 O arm 0.91 of 0.99 hips 0.00/0.00 own 1.0 mix 0.0, pitch -0.15 of -0.15, fov 62 of +16, belt 0.90 of 0.87 up, lens 1.44 up, 0.09 off | 3710 out at -34.2/0.0/-3.1 yaw 268 O arm 0.11 of 0.95 hips 0.00/0.00 own 1.0 mix 0.0, pitch -0.15 of -0.15, fov 62 of +16, belt 0.90 of 0.89 up, lens 1.44 up, 0.16 off
(tail)
  [PASS] RP4 :: delve: in or behind a wall in 0 ticks  
  [PASS] RP5 :: delve: somebody half gone in 0 ticks, more than one gone in 0 (people by: 0) 
  [PASS] RP8 :: the Flagon, between the settle and the window: he is not to be seen on 0 of 12 looks: he stood 0.20 m from there, room 2.5
  [PASS] RP8 :: the Flagon, behind the settle: he is not to be seen on 0 of 12 looks: he stood 0.01 m from there, room 3.6
  [PASS] RP9 :: with room it cannot come to counted as room he is lost there: yaw 1120 20 ticks at his head arm 0.44 of 2.83 raise 0.00 stopped by 1, [inf, inf, inf] | he stood 0.20 m from there, room 2.5 | he stood 0.01 m from there, room 3.6
ROOM LENS PLACES: 2 failed
WARNING: 1 ObjectDB instance was leaked at exit (run with `--verbose` for details).
   at: cleanup (core/object/object.cpp:2609)
```

**test_tall_foe_in_hall** (rc=1, 57 s)
```
  [FAIL] TF1 :: a host without one: 1 of 24 not whole: corner, 3.0 m, 2.1 tall: { "his crest": (-1.06, 0.52) } (arm 1.9, lens 2.8 up, pitch -0.66, fov 61, tight true, turned 0.30 at big 0.60, half the picture 0.89, his crown at 0.58, its at -0.89)
(tail)
       back to the side wall, 3.0 m, 2.1 tall: both whole (arm 3.1, lens 2.8 up, pitch -0.34, fov 61, tight true, turned 0.01 at big 0.60, half the picture 0.89, his crown at 0.21, its at -0.57)
       back to the side wall, 3.0 m, 2.5 tall: { "his crest": (-0.64, 1.07) } (arm 0.7, lens 3.1 up, pitch -0.76, fov 62, tight true, turned -0.33 at big 1.00, half the picture 0.90, his crown at 0.30, its at -0.54)
       corner, 1.5 m, 2.1 tall: { "soles": (0.26, -1.04), "his soles": (-0.4, -1.36) } (arm 2.4, lens 2.7 up, pitch -0.33, fov 61, tight true, turned 0.00 at big 0.60, half the picture 0.89, his crown at 0.27, its at -0.45)
       corner, 1.5 m, 2.5 tall: both whole (arm 0.7, lens 3.1 up, pitch -0.76, fov 61, tight true, turned -0.29 at big 1.00, half the picture 0.89, his crown at 0.34, its at -0.62)
       corner, 3.0 m, 2.1 tall: { "soles": (0.43, -1.14), "his soles": (-0.78, -1.28), "his crest": (-1.05, -0.01) } (arm 2.4, lens 2.8 up, pitch -0.34, fov 61, tight true, turned 0.21 at big 0.60, half the picture 0.89, his crown at 0.45, its at -0.89)
       corner, 3.0 m, 2.5 tall: { "his crest": (-1.53, 0.71) } (arm 0.9, lens 3.2 up, pitch -0.82, fov 61, tight true, turned 0.15 at big 1.00, half the picture 0.89, his crown at 0.52, its at -1.29)
  [PASS] TF4 :: planted: 16 of 24 not whole
TALL FOE IN HALL: 7 checks, 1 failed
```

**Taken by GT8, 13:15 UTC: test_room_lens_places, test_room_lens, test_tall_foe_in_hall.** What is not named here is free.

**test_room_lens_places on 1f1cbbd1: RP8 and RP9 green, RP2 and RP6 red in the delve, number for number as in my mended run of f53def45:** 7 changes (5 allowed), his own eyes 8 % of the ticks (5 allowed), the same four places at the same ticks (1092, 1324, 1522, 3710). With `--fixed-fps 60` it is the same every time, so this is the lens, not chance. On 081c7f1d, before the cure for the settle: 4 changes, 3 %. test_room_lens: green.

**test_tall_foe_in_hall on 1f1cbbd1: the one row TF1 as before** (host without a view, corner, 3.0 m, 2.1 m tall, crest 6 % out). The new print: turned 0.30 at big 0.60, half the picture 0.89, his crown at 0.58, the foe's at -0.89.

