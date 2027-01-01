# Result 0101_120239_weapons-full5-p8_gt8 (FINAL, 12:45 UTC, by GT8)
- branch: claude/prod-weapons-lens-0702@081c7f1d; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | verdict | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|---|
| test_big_foe_camera | PASS | 0 | 77 | 0 | 0 |
| test_lock_choice | PASS | 0 | 46 | 0 | 0 |
| test_room_lens | PASS | 0 | 403 | 0 | 0 |
| test_room_lens_places | **FAIL** | 1 | 310 | 0 | 1 |
| test_tall_foe_in_hall | **FAIL** | 1 | 54 | 0 | 0 |
| test_tight_camera | PASS | 0 | 116 | 0 | 0 |
| test_wall_camera | PASS | 0 | 67 | 0 | 0 |

**test_big_foe_camera** (rc=0, 77 s)
```
```

**test_lock_choice** (rc=0, 46 s)
```
```

**test_room_lens** (rc=0, 403 s)
```
```

**test_room_lens_places** (rc=1, 310 s)
```
  [FAIL] RP8 :: the Flagon, between the settle and the window: he is not to be seen on 1 of 12 looks: yaw 1120 20 ticks at his head arm 0.44 of 2.83 raise 0.00 | he stood 0.20 m from there, room 2.5
(tail)
  [PASS] RP7 :: delve: forward goes 0.3 degrees beside the middle of the picture 
  [PASS] RP4 :: delve: in or behind a wall in 0 ticks  
  [PASS] RP5 :: delve: somebody half gone in 0 ticks, more than one gone in 0 (people by: 0) 
  [FAIL] RP8 :: the Flagon, between the settle and the window: he is not to be seen on 1 of 12 looks: yaw 1120 20 ticks at his head arm 0.44 of 2.83 raise 0.00 | he stood 0.20 m from there, room 2.5
  [PASS] RP8 :: the Flagon, behind the settle: he is not to be seen on 0 of 12 looks: he stood 0.01 m from there, room 3.6
ROOM LENS PLACES: 1 failed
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

**test_tight_camera** (rc=0, 116 s)
```
```

**test_wall_camera** (rc=0, 67 s)
```
```

**Taken by GT8, 12:13 UTC: test_room_lens, test_room_lens_places, test_tall_foe_in_hall, test_big_foe_camera, test_wall_camera, test_tight_camera, test_whole_or_gone, test_lock_choice.** What is not named here is free.

**test_room_lens on 081c7f1d: green (403 s), without a script error; this is its first true verdict of this version** (on 3f0d66a2 its helper file did not parse). big_foe_camera and lock_choice: green.

**test_tall_foe_in_hall on 081c7f1d: one row red, TF1 for the host without a view of its own:** one place of 24, the corner at 3.0 m with a foe 2.1 m tall, his crest 6 % past the side of the picture (30 % on 3f0d66a2). The host with its own view is whole in all 24 (13 % past on 3f0d66a2).

**test_room_lens_places on 081c7f1d: the first run (2 red, RP2 in the delve and RP8 by the settle) is VOID, GT8's fault.** The suite's own head asks for `--fixed-fps 60`, and my runner left it out (it knew the words in one order only). It runs again with it; please do not act on those two rows.

**test_tight_camera and test_wall_camera: green on 081c7f1d.** test_whole_or_gone runs on the newer b456e151 (0101_123603_weapons-full6-p8) at GT8.

**test_room_lens_places on 081c7f1d with `--fixed-fps 60`, the true verdict: 37 of 38 rows green, RP8 red** (310 s). In the Flagon, between the settle and the window, he is not to be seen on 1 of 12 looks: 20 ticks at his head, arm 0.44 of 2.83, he stood 0.20 m from the wanted spot. It is the same look as in the void run (yaw 1120 and 760 are both 40 degrees), so it is steady, not chance. RP2 in the delve, red in the void run, is green. 0101_123603 (b456e151) does not ask for this suite; if the lens changed there, it should. Between 081c7f1d and b456e151 `player_controller.gd` changed in a few lines too, so RP8 on b456e151 is not known from here.

