# Result 1231_235344_weapons-lens4-p8_gt6 (FINAL, complete, by GT6)
- branch: claude/prod-weapons-p8 @ eb8c436b; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **4 pass, 3 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 1

taken by GT6: suites test_room_lens_places, test_room_lens, test_whole_or_gone, test_tight_camera, test_wall_camera, test_near_things, test_canopy_fade, 23:54 UTC. **What is not named here is free.**

**test_room_lens on eb8c436b: 22 of 24, 2 red (4 on 0a094f28).** His own eyes are nearly gone again: 3 % of the walk in the small house (35 % before), 1 change; 6 % and 2 changes on the upper floor (9 %, 4). RL1 and RL4 are green. Left is RL2 in the small house: in the middle of the picture in 191 and 198 of 1522 ticks, at the corner by the post, the end wall and the other corner, with the arm at 0.65 to 2.1 m; the same number as on 0ab33d31 (188 and 199).

**test_room_lens_places on eb8c436b: 15 of 20, 5 red, and for the houses it is the best commit so far.** Nobody is cut in cottage, home and Flagon (RP1: 0 ticks in 1325, 1204 and 1906), and his own eyes are gone again where they had come in: home 0 % and 0 changes (42 % and 6 on 0a094f28), the Flagon 0 % (9 %), cottage 8 % (19 %), delve 1 % (6 %).
Red:
- RP4, in or behind a wall, for single ticks: cottage 5, home 14, the Flagon 1, delve 7 (3, 5, 1, 0 before).
- RP1 in the delve: 80 of 9262 ticks, 0.86 % where 0.5 % is allowed; the first named with the hips at -1.04 and the arm on its way out ("0.95 of 4.00"). The delve's walk has another length in every run, so its shares compare badly (5 of 2642 before).

**test_whole_or_gone 29 of 29 and test_wall_camera 267 of 267: green. test_tight_camera 35 of 37:** TC1 twice, his face drawn with the lens at 0.49 m in the 1.5 m shaft, open and indoors, where 0.5 m is asked: one centimetre. It was green on 0a094f28, where his own eyes took over sooner.

test_canopy_fade had not begun: superseded by 0101_000618_weapons-lens5-p8 (a0fb322f), GT6 too.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_room_lens_places [--fixed-fps 60] | eb8c436b | **FAIL** rc=5 | 365 | 5.3 | 0 |
| test_room_lens | eb8c436b | **FAIL** rc=2 | 219 | 3.6 | 0 |
| test_whole_or_gone | eb8c436b | pass | 169 | 3.6 | 0 |
| test_tight_camera | eb8c436b | **FAIL** rc=2 | 100 | 3.5 | 0 |
| test_wall_camera | eb8c436b | pass | 50 | 3.6 | 0 |
| test_near_things | eb8c436b | pass | 98 | 3.9 | 0 |
| test_canopy_fade | eb8c436b | pass | 36 | 3.5 | 0 |

**test_room_lens_places [--fixed-fps 60]** @ eb8c436b (rc=5, 365 s)
```
  [FAIL] RP4 :: cottage: in or behind a wall in 5 ticks 504 at -0.3/0.0/-0.8 arm 2.54 own 0.0 mix 0.0 R; 563 at -1.8/0.0/-1.8 arm 1.70 own 0.0 mix 0.0 R; 663 at -1.8/0.0/-3.6 arm 0.64 own 0.0 mix 0.0 R; 665 at -1.8/0.0/-3.6 arm 0.60 own 0.0 mix 0.0 R; 666 at -1.8/0.0/-3.6 arm 0.59 own 0.0 mix 0.0 R;  696 out at -1.8/0.0/-3.6 yaw 543 R arm 0.26 of 0.29 hips 0.00/0.00 own 1.0 mix 0.0, pitch -0.15 of -0.15, fov 62 of +17, belt 0.97 of 0.97 up, lens 1.51 up, 0.20 off
  [FAIL] RP4 :: home: in or behind a wall in 14 ticks 63 at -0.2/0.0/0.8 arm 0.59 own 0.0 mix 0.0 R; 64 at -0.2/0.0/0.9 arm 0.63 own 0.0 mix 0.0 R; 240 at -2.7/0.5/1.3 arm 0.82 own 0.0 mix 0.0 R; 265 at -2.7/0.5/1.3 arm 0.89 own 0.0 mix 0.0 R; 333 at -2.7/0.5/1.3 arm 0.87 own 0.0 mix 0.0 R; 334 at -2.7/0.5/1.3 arm 0.86 own 0.0 mix 0.0 R; 336 at -2.7/0.5/1.3 arm 0.85 own 0.0 mix 0.0 R; 342 at -2.7/0.5/1.3 arm 0.82 own 0.0 mix 0.0 R; 346 at -2.7/0.5/1.3 arm 0.82 own 0.0 mix 0.0 R;  
  [FAIL] RP4 :: flagon: in or behind a wall in 1 ticks 275 at 4.2/0.0/-5.1 arm 1.33 own 0.0 mix 0.0 R;  
  [FAIL] RP1 :: delve: cut above the hips in 80 of 9262 ticks 982 cut at -32.5/0.0/-1.9 yaw -13 O arm 0.95 of 4.00 hips -0.13/-1.04 own 0.0 mix 0.0, pitch -0.15 of -0.15, fov 52 of +0, belt 0.90 of 0.89 up, lens 1.56 up, 1.01 off | 1082 cut at -33.5/0.0/-3.4 yaw 100 O arm 1.92 of 4.00 hips 0.16/-1.00 own 0.0 mix 0.0, pitch -0.23 of -0.15, fov 52 of +4, belt 0.38 of 0.87 up, lens 1.73 up, 1.93 off | 1144 cut at -33.8/0.0/-3.3 yaw 96 O arm 2.25 of 4.00 hips 0.25/-1.47 own 0.0 mix 0.0, pitch -0.28 of -0.15, fov 52 of +4, belt 0.19 of 0.87 up, lens 1.80 up, 1.68 off | 1170 cut at -33.9/0.0/-3.3 ya
  [FAIL] RP4 :: delve: in or behind a wall in 7 ticks 1213 at -8220.3/7.6/121.2 arm 0.60 own 0.0 mix 0.0 O; 1214 at -8220.3/7.6/121.2 arm 0.60 own 0.0 mix 0.0 O; 1215 at -8220.3/7.6/121.2 arm 0.60 own 0.0 mix 0.0 O; 1216 at -8220.3/7.6/121.2 arm 0.60 own 0.0 mix 0.0 O; 1217 at -8220.3/7.6/121.2 arm 0.60 own 0.0 mix 0.0 O; 1218 at -8220.3/7.6/121.2 arm 0.60 own 0.0 mix 0.0 O; 1219 at -8220.3/7.5/121.2 arm 0.60 own 0.0 mix 0.0 O;  9152 out at -8218.9/7.6/120.9 yaw 433 R arm 0.74 of 1.35 hips 0.00/0.00 own 1.0 mix 0.0, pitch -0.15 of -0.15, fov 62 of +18, belt 0.97 of 0.97 up, lens 1.51 up, 0.18 
```

**test_room_lens** @ eb8c436b (rc=2, 219 s)
```
  [FAIL] RL2 :: a small house, a host without one: in the middle of the picture in 191 of 1522 ticks looks round at the corner by the post after 0.57 s arm 1.96 raised 0.00 side 0.62 narrow 0.6; looks round at the end wall after 1.43 s arm 0.74 raised 0.00 side 0.65 narrow 0.0; looks round at the other corner after 1.40 s arm 0.68 raised 0.00 side -0.32 narrow 0.0; looks round at the other corner after 3.35 s arm 1.05 raised 1.00 side -0.80 narrow 0.0; looks round at the other corner after 4.02 s arm 0.92 raised 1.00 side 0.47 narrow 0.0; 
  [FAIL] RL2 :: a small house, a host with its own view: in the middle of the picture in 198 of 1522 ticks looks round at the corner by the post after 0.55 s arm 2.10 raised 0.00 side 0.68 narrow 0.5; looks round at the corner by the post after 4.10 s arm 0.85 raised 0.70 side -0.05 narrow 0.0; looks round at the other corner after 1.30 s arm 0.65 raised 0.00 side 0.20 narrow 0.0; looks round at the other corner after 3.23 s arm 1.02 raised 1.00 side -0.80 narrow 0.0; looks round at the other corner after 3.90 s arm 0.92 raised 1.00 side -0.05 narrow 0.0; 
ROOM LENS: 24 checks, 2 failed
```

**test_tight_camera** @ eb8c436b (rc=2, 100 s)
```
  [FAIL] TC1 :: 1.5 m shaft, open, his face: nearest drawn head 0.49 m (yaw 45 pitch 0.3 arm 0.58 his own view 0.00), not drawn in 0 of 24 looks
  [FAIL] TC1 :: 1.5 m shaft, indoors, his face: nearest drawn head 0.49 m (yaw 0 pitch -0.3 arm 0.59 his own view 0.00), not drawn in 0 of 24 looks
TIGHT CAMERA: 37 checks, 2 failed
```
