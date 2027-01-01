# Result 0101_002248_weapons-walls2-p8_gt6 (FINAL, complete, by GT6)
- branch: claude/prod-weapons-p8-walls @ b4e7b856; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **0 pass, 2 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

taken by GT6: suites test_room_lens_places, test_room_lens, 00:24 UTC. **What is not named here is free.**

**test_room_lens_places on b4e7b856: 17 of 20, 3 red, RP4 alone: 9 ticks in all over some 8,000** (30 on 41a0e9d4). The home's stair is cured, 1 tick for 20; the Flagon 0; the delve the same two on the wall's face, 0.00 m deep. What is left is **the cottage's stair, 6 ticks within a tenth of a second** (909 to 915, from 1.6/1.0/-2.1), 0.50 to 0.71 m deep and "clear" each time. All else green. The lines whole:
```
  [FAIL] RP4 :: cottage: in or behind a wall in 6 ticks 909 at 1.6/1.0/-2.1 arm 2.07 own 0.0 mix 0.0 R, 0.98 of 2.11 n (0.0, 0.0, -1.0) deep 0.50 clear up 1.27; 911 at 1.7/1.0/-2.1 arm 2.07 own 0.0 mix 0.0 R, 1.05 of 2.10 n (0.0, 0.0, -1.0) deep 0.67 clear up 1.35; 912 at 1.7/1.0/-2.1 arm 1.99 own 0.0 mix 0.0 R, 1.05 of 2.02 n (0.0, 0.0, -1.0) deep 0.71 clear up 1.37; 913 at 1.8/1.1/-2.1 arm 1.87 own 0.0 mix 0.0 R, 1.09 of 1.92 n (0.0, 0.0, -1.0) deep 0.69 clear up 1.28; 914 at 2.0/1.2/-2.1 arm 1.70 own 0.0 mix 0.0 R, 1.33 of 1.80 n (1.0, 0.0, 0.0) deep 0.40 clear up 1.16; 915 at 2.0/1.3/-2.1 arm 1.50 own 0.0 mix 0.0 R, 1.35 of 1.62 n (1.0, 0.0, 0.0) deep 0.22 clear up 1.16;  694 out at -1.8/0.0/-3.6 yaw 539 R arm 0.25 of 0.26 hips 0.00/0.00 own 1.0 mix 0.0, pitch -0.15 of -0.15, fov 62 of +17, belt 0.97 of 0.97 up, lens 1.51 up, 0.21 off
  [FAIL] RP4 :: home: in or behind a wall in 1 ticks 825 at -2.7/1.6/0.0 arm 2.08 own 0.0 mix 0.0 R, 1.71 of 2.14 n (0.0, 0.0, -1.0) deep 0.17 clear up 1.25;  
  [FAIL] RP4 :: delve: in or behind a wall in 2 ticks 1195 at -34.2/0.0/-3.1 arm 0.58 own 0.0 mix 0.0 R, 0.32 of 0.35 n (1.0, 0.0, 0.0) deep 0.00 0.53 of 0.58 n (1.0, 0.0, 0.0) deep 0.00 up 1.79; 3534 at -34.2/0.0/-3.1 arm 0.56 own 0.0 mix 0.0 R, 0.32 of 0.34 n (1.0, 0.0, 0.0) deep 0.00 0.53 of 0.56 n (1.0, 0.0, 0.0) deep 0.00 up 1.79;  1440 out at -32.5/0.0/-1.3 yaw 184 O arm 0.77 of 2.58 hips 0.00/0.00 own 1.0 mix 0.0, pitch -0.15 of -0.15, fov 62 of +12, belt 0.89 of 0.91 up, lens 1.43 up, 0.16 off
```

**test_room_lens on b4e7b856: 22 of 24, the known RL2 twice** (the small house, in the middle of the picture: in 191 of 1522 in 0 of 1522 in 198 of 1522 in 0 of 1522 ; 191 and 198 on a0fb322f). Nothing else red.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_room_lens_places [--fixed-fps 60] | b4e7b856 | **FAIL** rc=3 | 219 | 5.1 | 0 |
| test_room_lens | b4e7b856 | **FAIL** rc=2 | 209 | 3.6 | 0 |

**test_room_lens_places [--fixed-fps 60]** @ b4e7b856 (rc=3, 219 s)
```
  [FAIL] RP4 :: cottage: in or behind a wall in 6 ticks 909 at 1.6/1.0/-2.1 arm 2.07 own 0.0 mix 0.0 R, 0.98 of 2.11 n (0.0, 0.0, -1.0) deep 0.50 clear up 1.27; 911 at 1.7/1.0/-2.1 arm 2.07 own 0.0 mix 0.0 R, 1.05 of 2.10 n (0.0, 0.0, -1.0) deep 0.67 clear up 1.35; 912 at 1.7/1.0/-2.1 arm 1.99 own 0.0 mix 0.0 R, 1.05 of 2.02 n (0.0, 0.0, -1.0) deep 0.71 clear up 1.37; 913 at 1.8/1.1/-2.1 arm 1.87 own 0.0 mix 0.0 R, 1.09 of 1.92 n (0.0, 0.0, -1.0) deep 0.69 clear up 1.28; 914 at 2.0/1.2/-2.1 arm 1.70 own 0.0 mix 0.0 R, 1.33 of 1.80 n (1.0, 0.0, 0.0) deep 0.40 clear up 1.16; 915 at 2.0/1.3/-2.1 
  [FAIL] RP4 :: home: in or behind a wall in 1 ticks 825 at -2.7/1.6/0.0 arm 2.08 own 0.0 mix 0.0 R, 1.71 of 2.14 n (0.0, 0.0, -1.0) deep 0.17 clear up 1.25;  
  [FAIL] RP4 :: delve: in or behind a wall in 2 ticks 1195 at -34.2/0.0/-3.1 arm 0.58 own 0.0 mix 0.0 R, 0.32 of 0.35 n (1.0, 0.0, 0.0) deep 0.00 0.53 of 0.58 n (1.0, 0.0, 0.0) deep 0.00 up 1.79; 3534 at -34.2/0.0/-3.1 arm 0.56 own 0.0 mix 0.0 R, 0.32 of 0.34 n (1.0, 0.0, 0.0) deep 0.00 0.53 of 0.56 n (1.0, 0.0, 0.0) deep 0.00 up 1.79;  1440 out at -32.5/0.0/-1.3 yaw 184 O arm 0.77 of 2.58 hips 0.00/0.00 own 1.0 mix 0.0, pitch -0.15 of -0.15, fov 62 of +12, belt 0.89 of 0.91 up, lens 1.43 up, 0.16 off
```

**test_room_lens** @ b4e7b856 (rc=2, 209 s)
```
  [FAIL] RL2 :: a small house, a host without one: in the middle of the picture in 191 of 1522 ticks looks round at the corner by the post after 0.57 s arm 1.96 raised 0.00 side 0.62 narrow 0.6; looks round at the end wall after 1.43 s arm 0.74 raised 0.00 side 0.65 narrow 0.0; looks round at the other corner after 1.40 s arm 0.68 raised 0.00 side -0.32 narrow 0.0; looks round at the other corner after 3.35 s arm 1.06 raised 1.00 side -0.80 narrow 0.0; looks round at the other corner after 4.02 s arm 0.92 raised 1.00 side 0.47 narrow 0.0; 
  [FAIL] RL2 :: a small house, a host with its own view: in the middle of the picture in 198 of 1522 ticks looks round at the corner by the post after 0.55 s arm 2.10 raised 0.00 side 0.68 narrow 0.5; looks round at the corner by the post after 4.10 s arm 0.85 raised 0.70 side -0.05 narrow 0.0; looks round at the other corner after 1.30 s arm 0.65 raised 0.00 side 0.20 narrow 0.0; looks round at the other corner after 3.23 s arm 1.02 raised 1.00 side -0.80 narrow 0.0; looks round at the other corner after 3.90 s arm 0.92 raised 1.00 side -0.05 narrow 0.0; 
ROOM LENS: 24 checks, 2 failed
```
