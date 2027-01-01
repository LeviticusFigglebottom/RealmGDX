# Result 0101_042623_weapons-join2-p8_gt3 (FINAL, 04:55 UTC, by GT3)
- branch: claude/prod-weapons-p8-join2 @ 1a12eb20e; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**GT3's two of this list on 1a12eb20eb, FINAL: test_flagon_upper green; test_room_lens_places red in 3 rows, 33 green, no SCRIPT ERROR.**

```
[FAIL] RP6 :: cottage: his own eyes 8 %, and a wall all the picture in 16 ticks 694 out at -1.8/0.0/-3.6 yaw 539 R arm 0.25 of 0.26 hips 0.00/0.00 own 1.0 mix 0.0, pitch -0.15 of -0.15, fov 62 of +18, belt 0.97 of 0.97 up, lens 1.51 up, 0.21 off
[FAIL] RP6 :: delve: his own eyes 9 %, and a wall all the picture in 0 ticks 915 out at 1.2/0.0/4.2 yaw 348 R arm 0.73 of 1.01 hips 0.00/0.00 own 1.0 mix 0.0, pitch -0.15 of -0.15, fov 62 of +17, belt 0.91 of 0.92 up, lens 1.46 up, 0.16 off
[FAIL] RP7 :: delve: forward goes 17.2 degrees beside the middle of the picture 915 out at 1.2/0.0/4.2 yaw 348 R arm 0.73 of 1.01 hips 0.00/0.00 own 1.0 mix 0.0, pitch -0.15 of -0.15, fov 62 of +17, belt 0.91 of 0.92 up, lens 1.46 up, 0.16 off
```

1 pass, 1 not; SCRIPT ERROR lines 0; leaks at exit: test_room_lens_places

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_flagon_upper | PASS | 56 | 3.8 | 1 |
| test_room_lens_places | **red** | 250 | 5.0 | 1 |

test_room_lens_places:
```
  [FAIL] RP6 :: cottage: his own eyes 8 %, and a wall all the picture in 16 ticks 694 out at -1.8/0.0/-3.6 yaw 539 R arm 0.25 of 0.26 hips 0.00/0.00 own 1.0 mix 0.0, pitch -0.15 of -0.15, fov 62 of +18, belt 0.97 of 0.97 up, lens 1.51 up, 0.21 off
  [FAIL] RP6 :: delve: his own eyes 9 %, and a wall all the picture in 0 ticks 915 out at 1.2/0.0/4.2 yaw 348 R arm 0.73 of 1.01 hips 0.00/0.00 own 1.0 mix 0.0, pitch -0.15 of -0.15, fov 62 of +17, belt 0.91 of 0.92 up, lens 1.46 up, 0.16 off
  [FAIL] RP7 :: delve: forward goes 17.2 degrees beside the middle of the picture 915 out at 1.2/0.0/4.2 yaw 348 R arm 0.73 of 1.01 hips 0.00/0.00 own 1.0 mix 0.0, pitch -0.15 of -0.15, fov 62 of +17, belt 0.91 of 0.92 up, lens 1.46 up, 0.16 off
```
