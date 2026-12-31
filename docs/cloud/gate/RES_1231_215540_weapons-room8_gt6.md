# Result 1231_215540_weapons-room8_gt6 (FINAL, complete, by GT6)
- branch: claude/prod-weapons-p8 @ b9f840b9; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **0 pass, 2 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

taken by GT6: suites test_tall_foe_in_hall, test_room_lens_places, 21:58 UTC. **What is not named here is free.**

**test_tall_foe_in_hall on b9f840b9: 3 of 7, a little better:** TF2 99 and 101 of 1238 ticks (122 and 119 on 7126e1a2), 0.85 and 0.28 s on end, still only the soles and still by a hair (-1.01, -1.02). TF1 unchanged, the one picture of the corner at 1.5 m from a foe of 2.5 m, to the last digit.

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
