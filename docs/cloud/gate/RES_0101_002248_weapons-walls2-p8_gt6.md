# Result 0101_002248_weapons-walls2-p8_gt6 (part, 1 to come, by GT6)
- branch: claude/prod-weapons-p8-walls @ b4e7b856; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **0 pass, 1 red, 1 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

taken by GT6: suites test_room_lens_places, test_room_lens, 00:24 UTC. **What is not named here is free.**

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_room_lens_places [--fixed-fps 60] | b4e7b856 | **FAIL** rc=3 | 219 | 5.1 | 0 |

**test_room_lens_places [--fixed-fps 60]** @ b4e7b856 (rc=3, 219 s)
```
  [FAIL] RP4 :: cottage: in or behind a wall in 6 ticks 909 at 1.6/1.0/-2.1 arm 2.07 own 0.0 mix 0.0 R, 0.98 of 2.11 n (0.0, 0.0, -1.0) deep 0.50 clear up 1.27; 911 at 1.7/1.0/-2.1 arm 2.07 own 0.0 mix 0.0 R, 1.05 of 2.10 n (0.0, 0.0, -1.0) deep 0.67 clear up 1.35; 912 at 1.7/1.0/-2.1 arm 1.99 own 0.0 mix 0.0 R, 1.05 of 2.02 n (0.0, 0.0, -1.0) deep 0.71 clear up 1.37; 913 at 1.8/1.1/-2.1 arm 1.87 own 0.0 mix 0.0 R, 1.09 of 1.92 n (0.0, 0.0, -1.0) deep 0.69 clear up 1.28; 914 at 2.0/1.2/-2.1 arm 1.70 own 0.0 mix 0.0 R, 1.33 of 1.80 n (1.0, 0.0, 0.0) deep 0.40 clear up 1.16; 915 at 2.0/1.3/-2.1 
  [FAIL] RP4 :: home: in or behind a wall in 1 ticks 825 at -2.7/1.6/0.0 arm 2.08 own 0.0 mix 0.0 R, 1.71 of 2.14 n (0.0, 0.0, -1.0) deep 0.17 clear up 1.25;  
  [FAIL] RP4 :: delve: in or behind a wall in 2 ticks 1195 at -34.2/0.0/-3.1 arm 0.58 own 0.0 mix 0.0 R, 0.32 of 0.35 n (1.0, 0.0, 0.0) deep 0.00 0.53 of 0.58 n (1.0, 0.0, 0.0) deep 0.00 up 1.79; 3534 at -34.2/0.0/-3.1 arm 0.56 own 0.0 mix 0.0 R, 0.32 of 0.34 n (1.0, 0.0, 0.0) deep 0.00 0.53 of 0.56 n (1.0, 0.0, 0.0) deep 0.00 up 1.79;  1440 out at -32.5/0.0/-1.3 yaw 184 O arm 0.77 of 2.58 hips 0.00/0.00 own 1.0 mix 0.0, pitch -0.15 of -0.15, fov 62 of +12, belt 0.89 of 0.91 up, lens 1.43 up, 0.16 off
```
