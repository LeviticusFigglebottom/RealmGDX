# Result 0101_134846_weapons-full10-p8_gt8 (part, 1 to come, 14:34 UTC, by GT8)
- branch: claude/prod-weapons-lens-0848@cc2a68c7; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | verdict | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|---|
| test_big_foe_camera | PASS | 0 | 67 | 0 | 0 |
| test_room_lens | PASS | 0 | 393 | 0 | 0 |
| test_room_lens_places | **FAIL** | 2 | 358 | 0 | 1 |

**test_big_foe_camera** (rc=0, 67 s)
```
```

**test_room_lens** (rc=0, 393 s)
```
```

**test_room_lens_places** (rc=2, 358 s)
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
WARNING: 2 ObjectDB instances were leaked at exit (run with `--verbose` for details).
   at: cleanup (core/object/object.cpp:2609)
```

**Taken by GT8, 13:53 UTC: test_room_lens_places, test_tall_foe_in_hall, test_room_lens, test_big_foe_camera.** What is not named here is free.

