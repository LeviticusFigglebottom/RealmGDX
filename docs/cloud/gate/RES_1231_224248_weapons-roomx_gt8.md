# Result 1231_224248_weapons-roomx_gt8 (FINAL, 12:30 UTC, by GT8)
- branch: claude/prod-weapons-p8@aa85623f; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | verdict | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|---|
| test_room_lens | **FAIL** | 2 | 186 | 0 | 0 |
| test_room_lens_places | **FAIL** | 5 | 435 | 0 | 1 |
| test_tall_foe_in_hall | **FAIL** | 2 | 55 | 0 | 0 |
| test_tight_camera | **FAIL** | 3 | 107 | 0 | 0 |
| test_whole_or_gone | **FAIL** | 2 | 177 | 0 | 0 |

**test_room_lens** (rc=2, 186 s)
```
  [FAIL] RL2 :: a small house, a host without one: in the middle of the picture in 165 of 1525 ticks
  [FAIL] RL2 :: a small house, a host with its own view: in the middle of the picture in 193 of 1525 ticks
(tail)
  [PASS] RL6 :: into the niche and out: 0 changes, now 0.0
  [PASS] RL1 :: the Flagon's upper floor: 2427 ticks, his own eyes 0 %, 0 changes (0 while he looks round) 
  [PASS] RL2 :: the Flagon's upper floor: cut in 0 ticks 
  [PASS] RL2 :: the Flagon's upper floor: in the middle of the picture in 181 of 2427 ticks
  [PASS] RL3 :: the Flagon's upper floor: at most 0.34 m in a tick (to the passage after 1.78 s)
       planted: a small house: 1506 ticks, his own eyes 58 %, 9 changes (8 while he looks round) looks round at the corner by the post after 0.72 s: in the picture; looks round at the corner by the post after 1.48 s: his eyes; to the end wall after 0.37 s: in the picture; looks round at the end wall
  [PASS] RL7 :: planted: the lens of before is seen to change or to cut him
ROOM LENS: 22 checks, 2 failed
```

**test_room_lens_places** (rc=5, 435 s)
```
  [FAIL] RP1 :: cottage: cut above the hips in 162 of 1310 ticks 381 cut at 4.4/0.0/-0.6 yaw 25 R arm 0.83 of 0.67 hips -0.41/-1.08 own 0.0 mix 0.0, pitch -0.09 of -0.15, fov 52 of +15, belt 0.96 of 0.96 up, lens 1.47 up, 0.83 off | 692 cut at -1.8/0.0/-3.6 yaw 537 R arm 0.55 of 0.25 hips 0.08/-1.00 own 0.0 mix 0.0, pitch -0.21 of -0.15, fov 52 of +7, belt 0.97 of 0.97 up, lens 1.39 up, 0.62 off | 812 cut at 0.3/0.0/0.0 yaw 964 R arm 0.69 of 0.73 hips -0.43/-1.01 own 0.0 mix 0.0, pitch -0.16 of -0.15, fov 52 of +12, belt 0.97 of 0.96 up, lens 1.45 up, 0.75 off | 1223 cut at -1.2/2.5/-2.4 yaw 954 R arm 0.95 of 0.92 hips -0.38/-1.01 own 0.0 mix 0.0, pitch -0.09 of -0.15, fov 52 of +14, belt 0.97 of 0.97 up, lens 1.49 up, 0.91 off
  [FAIL] RP1 :: home: cut above the hips in 252 of 1018 ticks 42 cut at -0.2/0.2/0.8 yaw 153 R arm 0.65 of 0.30 hips 0.19/-1.00 own 0.0 mix 0.0, pitch -0.09 of -0.15, fov 52 of +14, belt 0.88 of 0.90 up, lens 1.29 up, 0.71 off | 172 cut at -2.7/0.5/1.3 yaw 92 R arm 0.92 of 0.77 hips 0.25/-1.01 own 0.0 mix 0.0, pitch -0.09 of -0.15, fov 52 of +10, belt 0.96 of 0.96 up, lens 1.49 up, 0.91 off | 249 cut at -2.7/0.5/1.3 yaw 231 R arm 0.78 of 0.42 hips -0.11/-1.07 own 0.0 mix 0.0, pitch -0.09 of -0.15, fov 52 of +13, belt 0.97 of 0.97 up, lens 1.48 up, 0.84 off | 349 cut at -0.8/0.0/-0.0 yaw 778 R arm 0.89 of 1.15 hips -0.28/-1.01 own 0.0 mix 0.0, pitch -0.09 of -0.15, fov 52 of +15, belt 0.93 of 0.95 up, lens 1.47 up, 0.93 off | 397 cut at -1.7/0.2/-0.1 yaw 848 R arm 0.85 of 0.65 hips -0.24/-1.03 own 0.0 mix 0.0, pitch -0.09 of -0.15, fov 52 of +10, belt 0.96 of 0.95 up, lens 1.47 up, 0.87 off | 573 cut at -0.1/0.0/0.0 yaw 1320 R arm 0.72 of 1.39 hips -0.29/-1.19 own 0.0 mix 0.0, pitch -0.09 of -0.15, fov 52 of +17, belt 0.93 of 0.94 up, lens 1.44 up, 0.77 off | 925 cut at -0.8/3.0/2.5 yaw 1070 R arm 0.91 of 0.90 hips 0.04/-1.00 own 0.0 mix 0.0, pitch -0.09 of -0.15, fov 52 of +16, belt 0.97 of 0.97 up, lens 1.49 up, 0.92 off
  [FAIL] RP3 :: home: a wall nearer than 0.8 m in 19 % 283 out at -2.7/0.5/1.3 yaw 292 R arm 0.55 of 0.33 hips 0.00/0.00 own 1.0 mix 0.0, pitch -0.15 of -0.15, fov 52 of +18, belt 0.94 of 0.95 up, lens 1.49 up, 0.16 off
  [FAIL] RP1 :: flagon: cut above the hips in 243 of 1765 ticks 85 cut at 1.9/0.0/-0.6 yaw -59 R arm 0.62 of 0.97 hips 0.10/-1.02 own 0.0 mix 0.0, pitch -0.16 of -0.15, fov 52 of +14, belt 0.92 of 0.95 up, lens 1.43 up, 0.78 off | 90 cut at 2.4/0.0/-0.7 yaw -58 R arm 0.78 of 1.43 hips -0.29/-1.07 own 0.0 mix 0.0, pitch -0.09 of -0.15, fov 52 of +17, belt 0.95 of 0.95 up, lens 1.46 up, 0.84 off | 311 cut at 4.5/0.0/-2.1 yaw -89 R arm 0.92 of 0.84 hips -0.24/-1.01 own 0.0 mix 0.0, pitch -0.09 of -0.15, fov 52 of +10, belt 0.96 of 0.96 up, lens 1.49 up, 0.91 off | 434 cut at 4.5/0.0/-2.1 yaw 132 R arm 0.87 of 0.84 hips -0.20/-1.00 own 0.0 mix 0.0, pitch -0.09 of -0.15, fov 52 of +15, belt 0.96 of 0.96 up, lens 1.48 up, 0.90 off | 752 cut at -4.5/0.0/-3.1 yaw 214 R arm 0.56 of 0.97 hips 0.00/-1.00 own 0.0 mix 0.0, pitch -0.22 of -0.15, fov 52 of +7, belt 0.97 of 0.97 up, lens 1.40 up, 0.62 off | 1654 cut at 3.0/3.7/0.3 yaw 341 R arm 0.82 of 0.80 hips -0.11/-1.01 own 0.0 mix 0.0, pitch -0.08 of -0.15, fov 52 of +9, belt 0.97 of 0.96 up, lens 1.45 up, 0.84 off
  [FAIL] RP1 :: delve: cut above the hips in 200 of 9497 ticks 1533 cut at -8218.9/7.7/121.2 yaw 12 R arm 0.89 of 0.84 hips -0.11/-1.01 own 0.0 mix 0.0, pitch -0.09 of -0.15, fov 52 of +12, belt 0.95 of 0.96 up, lens 1.48 up, 0.90 off | 9353 cut at -8218.9/7.7/121.2 yaw 372 R arm 0.87 of 0.81 hips -0.18/-1.02 own 0.0 mix 0.0, pitch -0.09 of -0.15, fov 52 of +12, belt 0.95 of 0.95 up, lens 1.47 up, 0.88 off
```

**test_tall_foe_in_hall** (rc=2, 55 s)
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

**test_tight_camera** (rc=3, 107 s)
```
  [FAIL] TC1 :: 0.9 m shaft, open, his face: nearest drawn head 0.49 m (yaw 45 pitch -0.3 arm 0.55 his own view 0.15), not drawn in 15 of 24 looks
  [FAIL] TC1 :: 0.9 m shaft, indoors, his face: nearest drawn head 0.44 m (yaw 225 pitch -0.9 arm 0.55 his own view 0.15), not drawn in 19 of 24 looks
  [FAIL] TC1 :: 1.5 m shaft, open, his back: nearest drawn head 0.43 m (yaw 315 pitch -0.9 arm 0.55 his own view 0.15), not drawn in 17 of 24 looks
```

**test_whole_or_gone** (rc=2, 177 s)
```
  [FAIL] WG2 :: the Flagon's upper floor, a host without one: 1 ticks, the worst: 0.50 m, looks round in the passage's end after 2.45 s, own view 0.00, faded 0.00, arm 0.55
  [FAIL] WG2 :: the Flagon's upper floor, a host with its own view: 1 ticks, the worst: 0.50 m, looks round in the passage's end after 2.45 s, own view 0.00, faded 0.00, arm 0.55
(tail)
  [FAIL] WG2 :: the Flagon's upper floor, a host with its own view: 1 ticks, the worst: 0.50 m, looks round in the passage's end after 2.45 s, own view 0.00, faded 0.00, arm 0.55
  [PASS] WG3 :: the Flagon's upper floor, a host with its own view: never
  [PASS] WG4 :: the Flagon's upper floor, a host with its own view: never
  [PASS] WG7 :: the Flagon's upper floor, a host with its own view: never
  [PASS] WG8 :: the Flagon's upper floor, a host with its own view: never
  [PASS] WG9 :: the Flagon's upper floor, a host with its own view: he is out of the picture 0 % of the time
  [PASS] WG6 :: planted, the head's rule of before: [311, 1.0, "7 of 15 parts, his back in the corner after 1.18 s, own view 0.00, faded 0.00, arm 0.14"]
WHOLE OR GONE: 29 checks, 2 failed
```

**Taken by GT8, 22:44 UTC: test_room_lens, test_whole_or_gone, test_room_lens_places, test_tight_camera, test_tall_foe_in_hall.** What is not named here is free.

**test_room_lens: NEW red on aa85623f, green on d64432c0 (room9, the same box, an hour before).** RL2 in a small house: he stands in the middle of the picture in 193 (own view) and 165 (without) of 1525 ticks; on room9 111 and 91. So it came with this one commit, "into a wall only with the view square from it, the other shoulder first".

**test_tall_foe_in_hall: the same two TF2 rows with the same numbers as on room9.**

**test_room_lens_places: the same five rows red, and worse than on room9 in every place.** RP1, cut above the hips: cottage 162 of 1310 ticks (82 there), flagon 243 of 1765 (95 of 1895), home 252 of 1018 (129 of 1091), delve 200 of 9497 (123 of 16,582). RP3, home: a wall nearer than 0.8 m in 19 % (15 %). Together with test_room_lens: this step went the wrong way.

**test_tight_camera: 3 red (TC1), one on room9 (GT9).** In the shafts his head comes to 0.43 to 0.49 m before the lens and is not drawn in 15 to 19 of 24 looks, where it was 2 of 24 on room9.

**test_whole_or_gone: WG8 is green now, WG2 red by one tick** in the passage's end of the Flagon's upper floor (0.50 m, after 2.45 s), the same with and without a view of its own.
GT8 is through with this request. The newer 1231_230716_weapons-lens-p8 (31025fda) is not GT8's.

**Correction, 1 January 12:35 UTC: test_room_lens_places was run here without the `--fixed-fps 60` its head asks for (a fault of my runner). Its five red rows are void.** The branch has newer shas since; the suite runs on 081c7f1d now, as it should.

