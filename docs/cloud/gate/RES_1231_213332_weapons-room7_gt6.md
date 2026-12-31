# Result 1231_213332_weapons-room7_gt6 (FINAL, complete, by GT6)
- branch: claude/prod-weapons-p8 @ 7126e1a2; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **0 pass, 2 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 1

taken by GT6: suites test_tall_foe_in_hall, test_room_lens_places, 21:34 UTC. **What is not named here is free.**

**test_tall_foe_in_hall on 7126e1a2: 3 of 7, and nearly there:** 1 of 24 pictures not whole in each host (4 and 3 on d22897e2), both times the same place: the corner, 1.5 m from a foe of 2.5 m, the arm 0.1 and 0.3 m. Without a view of his own he is still not in that picture at all. TF2: 122 and 119 of 1238 ticks (129 and 141), only the soles, a hair over the edge (-1.01, -1.02); that row alone would go green with the lens a finger higher or the bound at -1.03. TF3 (ceiling) stays green at 13 %.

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
