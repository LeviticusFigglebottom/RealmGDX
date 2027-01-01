# Result 0101_001506_weapons-walls-p8_gt6 (FINAL, complete, by GT6)
- branch: claude/prod-weapons-p8-walls @ 41a0e9d4; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **0 pass, 1 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 1

taken by GT6: suites test_room_lens_places, 00:15 UTC. **What is not named here is free.**

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_room_lens_places [--fixed-fps 60] | 41a0e9d4 | **FAIL** rc=3 | 185 | 5.0 | 0 |

**test_room_lens_places [--fixed-fps 60]** @ 41a0e9d4 (rc=3, 185 s)
```
  [FAIL] RP4 :: cottage: in or behind a wall in 8 ticks 506 at -0.3/0.0/-0.8 arm 2.24 own 0.0 mix 0.0 R, 1.98 of 2.23 n (0.0, 0.0, -1.0) deep 0.18 1.99 of 2.24 n (0.0, 0.0, -1.0) deep 0.18 up 1.63; 665 at -1.8/0.0/-3.6 arm 0.60 own 0.0 mix 0.0 R, 0.53 of 0.69 n (0.0, 0.0, 1.0) deep 0.09 0.46 of 0.60 n (0.0, 0.0, 1.0) deep 0.07 up 1.45; 909 at 1.6/1.0/-2.1 arm 2.07 own 0.0 mix 0.0 R, 0.98 of 2.11 n (0.0, 0.0, -1.0) deep 0.50 clear up 1.27; 911 at 1.7/1.0/-2.1 arm 2.07 own 0.0 mix 0.0 R, 1.05 of 2.10 n (0.0, 0.0, -1.0) deep 0.67 clear up 1.35; 912 at 1.7/1.0/-2.1 arm 1.99 own 0.0 mix 0.0 R, 1.05
  [FAIL] RP4 :: home: in or behind a wall in 20 ticks 241 at -2.7/0.5/1.3 arm 0.88 own 0.0 mix 0.0 R, 0.56 of 0.68 n (-1.0, 0.0, 0.0) deep 0.96 0.72 of 0.88 n (-1.0, 0.0, 0.0) deep 1.00 up 1.95; 242 at -2.7/0.5/1.3 arm 0.96 own 0.0 mix 0.0 R, 0.59 of 0.71 n (-1.0, 0.0, 0.0) deep 0.07 0.79 of 0.96 n (-1.0, 0.0, 0.0) deep 0.83 up 2.07; 244 at -2.7/0.5/1.3 arm 0.95 own 0.0 mix 0.0 R, 0.59 of 0.71 n (-1.0, 0.0, 0.0) deep 0.07 0.79 of 0.95 n (-1.0, 0.0, 0.0) deep 0.84 up 2.06; 261 at -2.7/0.5/1.3 arm 0.90 own 0.0 mix 0.0 R, 0.65 of 0.78 n (-1.0, 0.0, 0.0) deep 0.07 0.75 of 0.90 n (-1.0, 0.0, 0.0) d
  [FAIL] RP4 :: delve: in or behind a wall in 2 ticks 1195 at -34.2/0.0/-3.1 arm 0.58 own 0.0 mix 0.0 R, 0.32 of 0.35 n (1.0, 0.0, 0.0) deep 0.00 0.53 of 0.58 n (1.0, 0.0, 0.0) deep 0.00 up 1.79; 3534 at -34.2/0.0/-3.1 arm 0.57 own 0.0 mix 0.0 R, 0.32 of 0.34 n (1.0, 0.0, 0.0) deep 0.00 0.53 of 0.57 n (1.0, 0.0, 0.0) deep 0.00 up 1.80;  1440 out at -32.5/0.0/-1.3 yaw 184 O arm 0.77 of 2.58 hips 0.00/0.00 own 1.0 mix 0.0, pitch -0.15 of -0.15, fov 62 of +12, belt 0.89 of 0.91 up, lens 1.43 up, 0.16 off
```
