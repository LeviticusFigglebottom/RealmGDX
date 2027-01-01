# Result 1231_221043_weapons-room9_gt8 (FINAL, 15:06 UTC, by GT8)
- branch: claude/prod-weapons-p8@d64432c0; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | verdict | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|---|
| test_room_lens | PASS | 0 | 191 | 0 | 0 |
| test_room_lens_places | **FAIL** | 5 | 831 | 0 | 1 |
| test_tall_foe_in_hall | **FAIL** | 2 | 50 | 0 | 0 |
| test_whole_or_gone | **FAIL** | 2 | 177 | 0 | 0 |

**test_room_lens** (rc=0, 191 s)
```
```

**test_room_lens_places** (rc=5, 831 s)
```
  [FAIL] RP1 :: cottage: cut above the hips in 82 of 1310 ticks 392 cut at 4.4/0.0/-0.6 yaw 45 R arm 0.89 of 0.85 hips -0.40/-1.01 own 0.0 mix 0.0 | 687 cut at -1.8/0.0/-3.6 yaw 530 R arm 0.55 of 0.32 hips -0.16/-1.00 own 0.0 mix 0.0 | 807 cut at 0.1/0.0/-0.0 yaw 953 R arm 0.74 of 0.69 hips -0.44/-1.02 own 0.0 mix 0.0
  [FAIL] RP1 :: home: cut above the hips in 129 of 1091 ticks 152 cut at -2.7/0.5/1.3 yaw 75 R arm 0.77 of 0.48 hips -0.19/-1.04 own 0.0 mix 0.0 | 402 cut at -1.7/0.2/-0.1 yaw 856 R arm 0.79 of 0.72 hips -0.23/-1.08 own 0.0 mix 0.0 | 463 cut at -1.7/0.2/-0.1 yaw 965 R arm 0.86 of 0.76 hips -0.15/-1.04 own 0.0 mix 0.0 | 577 cut at -0.1/0.0/0.0 yaw 1327 R arm 0.79 of 1.56 hips -0.26/-1.02 own 0.0 mix 0.0
  [FAIL] RP3 :: home: a wall nearer than 0.8 m in 15 % 180 out at -2.7/0.5/1.3 yaw 125 R arm 0.55 of 2.13 hips 0.00/0.00 own 1.0 mix 0.0
  [FAIL] RP1 :: flagon: cut above the hips in 95 of 1895 ticks 887 cut at -4.5/0.0/-3.1 yaw 235 R arm 0.90 of 0.87 hips 0.20/-1.01 own 0.0 mix 0.0 | 1828 cut at 3.0/3.7/0.3 yaw 420 R arm 0.95 of 0.94 hips -0.27/-1.00 own 0.0 mix 0.0
  [FAIL] RP1 :: delve: cut above the hips in 123 of 16582 ticks 632 cut at -21.2/0.0/-0.1 yaw 91 O arm 0.35 of 4.00 hips -0.37/-1.07 own 0.0 mix 0.3 | 1135 cut at -34.2/0.0/-3.1 yaw 230 R arm 0.80 of 0.61 hips -0.30/-1.05 own 0.0 mix 0.0 | 1221 cut at -34.2/0.0/-3.0 yaw 385 O arm 0.30 of 0.89 hips -0.27/-1.05 own 0.0 mix 0.9 | 16450 cut at -8218.9/7.6/120.9 yaw 33 R arm 0.91 of 0.88 hips -0.23/-1.01 own 0.0 mix 0.0
```

**test_tall_foe_in_hall** (rc=2, 50 s)
```
  [FAIL] TF2 :: a host without one: 30 of 1238 ticks, at most 0.17 s on end ({ "soles": (0.12, -1.07), "he is not in it": (0.0, 0.55) })
  [FAIL] TF2 :: a host with its own view: 43 of 1238 ticks, at most 0.22 s on end ({ "he is not in it": (0.0, 0.55) })
(tail)
       back to the side wall, 3.0 m, 2.1 tall: both whole (arm 3.1, lens 2.8 up, pitch -0.34, fov 61, tight true)
       back to the side wall, 3.0 m, 2.5 tall: { "his crest": (-0.64, 1.07) } (arm 0.7, lens 3.1 up, pitch -0.76, fov 62, tight true)
       corner, 1.5 m, 2.1 tall: { "soles": (0.29, -1.84) } (arm 0.3, lens 2.6 up, pitch -0.56, fov 61, tight true)
       corner, 1.5 m, 2.5 tall: { "soles": (0.19, -1.1), "his crest": (-0.6, 1.16) } (arm 0.3, lens 2.3 up, pitch -0.62, fov 77, tight true)
       corner, 3.0 m, 2.1 tall: { "soles": (0.26, -1.77), "head": (0.48, -1.17) } (arm 0.3, lens 2.9 up, pitch -0.58, fov 64, tight true)
       corner, 3.0 m, 2.5 tall: { "soles": (0.19, -1.1), "his crest": (-0.86, 1.16) } (arm 0.3, lens 2.3 up, pitch -0.64, fov 75, tight true)
  [PASS] TF4 :: planted: 16 of 24 not whole
TALL FOE IN HALL: 7 checks, 2 failed
```

**test_whole_or_gone** (rc=2, 177 s)
```
  [FAIL] WG8 :: the Flagon's upper floor, a host without one: 1 ticks, the worst: 0.42 s on end, 38 % of it, to the hero's room after 0.30 s, own view 0.00, faded 0.00, arm 0.95
  [FAIL] WG8 :: the Flagon's upper floor, a host with its own view: 1 ticks, the worst: 0.42 s on end, 38 % of it, to the hero's room after 0.30 s, own view 0.00, faded 0.00, arm 0.95
(tail)
  [PASS] WG2 :: the Flagon's upper floor, a host with its own view: never
  [PASS] WG3 :: the Flagon's upper floor, a host with its own view: never
  [PASS] WG4 :: the Flagon's upper floor, a host with its own view: never
  [PASS] WG7 :: the Flagon's upper floor, a host with its own view: never
  [FAIL] WG8 :: the Flagon's upper floor, a host with its own view: 1 ticks, the worst: 0.42 s on end, 38 % of it, to the hero's room after 0.30 s, own view 0.00, faded 0.00, arm 0.95
  [PASS] WG9 :: the Flagon's upper floor, a host with its own view: he is out of the picture 0 % of the time
  [PASS] WG6 :: planted, the head's rule of before: [311, 1.0, "7 of 15 parts, his back in the corner after 1.18 s, own view 0.00, faded 0.00, arm 0.14"]
WHOLE OR GONE: 29 checks, 2 failed
```

**Taken by GT8, 22:12 UTC: test_room_lens, test_tall_foe_in_hall, test_whole_or_gone, test_room_lens_places.** What is not named here is free.

**test_tall_foe_in_hall: 2 of 7 red, both TF2, and better than on every room sha before** (rooms 4 and 6 to 8 at GT6). With a view of its own: 43 of 1238 ticks, 0.22 s on end at most (101 to 322 ticks before). Without one: 30 ticks, 0.17 s on end (99 to 309 ticks and 0.85 to 1.60 s before). What is left is named "he is not in it" in both, and in one "soles". TF1 (the foe whole in all 24 looks) and TF3 are green.

**test_whole_or_gone: 27 green, 2 red, both WG8 by one single tick** (0.42 s on end, to the hero's room of the Flagon's upper floor, with and without a view of its own). WG2, red on room8 (b9f840b9) in four rows, is green; WG8 was 4 and 5 ticks there.

**test_room_lens_places: five rows red, as many as on rooms 2 to 7 (four on room8).** RP1, cut above the hips, against room8: cottage 82 ticks (172 there), flagon 95 (108), home 129 (73), delve 123 of 16,582 (47 of 2642: another length of walk, not to be compared). RP3 is new: at home a wall nearer than 0.8 m in 15 % of the looks.
The newer 1231_224248_weapons-roomx (aa85623f) is GT8's next.

**Correction, 1 January 12:35 UTC: test_room_lens_places was run here without the `--fixed-fps 60` its head asks for (a fault of my runner). Its five red rows are void.** The branch has newer shas since; the suite runs on 081c7f1d now, as it should.

