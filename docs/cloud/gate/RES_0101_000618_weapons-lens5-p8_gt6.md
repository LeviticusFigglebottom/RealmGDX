# Result 0101_000618_weapons-lens5-p8_gt6 (FINAL, complete, by GT6)
- branch: claude/prod-weapons-p8 @ a0fb322f; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **3 pass, 2 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

taken by GT6: suites test_room_lens_places, test_tight_camera, test_whole_or_gone, test_room_lens, test_actor_fade_and_stick, 00:09 UTC. **What is not named here is free.**

**test_tight_camera 37 of 37 and test_whole_or_gone 29 of 29: green. test_room_lens_places on a0fb322f: 17 of 20, 3 red, the best so far, and it ends by itself now (178 s, 365 to 830 before).** Red is RP4 alone, in or behind a wall for single ticks: cottage 4 of 1325, home 14 of 1204, the Flagon 1 of 1906. RP1, RP2 and RP3 are green in all four places; the delve is wholly green (cut in 6 of 3573 ticks). His own eyes: cottage 8 %, home 0 %, the Flagon 0 %, delve 1 %.
RP5 (guests at the lens) still has nobody near in three of the four places.

**test_room_lens on a0fb322f: 22 of 24, the same two red as on eb8c436b, RL2 in the small house:** in the middle of the picture where the left or right third is asked. Numbers in the rows below. Nothing else is red in this suite.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_room_lens_places [--fixed-fps 60] | a0fb322f | **FAIL** rc=3 | 178 | 5.0 | 0 |
| test_tight_camera | a0fb322f | pass | 102 | 3.5 | 0 |
| test_whole_or_gone | a0fb322f | pass | 172 | 3.5 | 0 |
| test_room_lens | a0fb322f | **FAIL** rc=2 | 211 | 3.6 | 0 |
| test_actor_fade_and_stick | a0fb322f | pass | 40 | 3.3 | 0 |

**test_room_lens_places [--fixed-fps 60]** @ a0fb322f (rc=3, 178 s)
```
  [FAIL] RP4 :: cottage: in or behind a wall in 4 ticks 563 at -1.8/0.0/-1.8 arm 1.70 own 0.0 mix 0.0 R; 663 at -1.8/0.0/-3.6 arm 0.64 own 0.0 mix 0.0 R; 665 at -1.8/0.0/-3.6 arm 0.60 own 0.0 mix 0.0 R; 666 at -1.8/0.0/-3.6 arm 0.59 own 0.0 mix 0.0 R;  696 out at -1.8/0.0/-3.6 yaw 543 R arm 0.26 of 0.29 hips 0.00/0.00 own 1.0 mix 0.0, pitch -0.15 of -0.15, fov 62 of +17, belt 0.97 of 0.97 up, lens 1.51 up, 0.20 off
  [FAIL] RP4 :: home: in or behind a wall in 14 ticks 63 at -0.2/0.0/0.8 arm 0.59 own 0.0 mix 0.0 R; 64 at -0.2/0.0/0.9 arm 0.63 own 0.0 mix 0.0 R; 240 at -2.7/0.5/1.3 arm 0.82 own 0.0 mix 0.0 R; 265 at -2.7/0.5/1.3 arm 0.89 own 0.0 mix 0.0 R; 333 at -2.7/0.5/1.3 arm 0.87 own 0.0 mix 0.0 R; 334 at -2.7/0.5/1.3 arm 0.86 own 0.0 mix 0.0 R; 336 at -2.7/0.5/1.3 arm 0.85 own 0.0 mix 0.0 R; 342 at -2.7/0.5/1.3 arm 0.82 own 0.0 mix 0.0 R; 346 at -2.7/0.5/1.3 arm 0.82 own 0.0 mix 0.0 R;  
  [FAIL] RP4 :: flagon: in or behind a wall in 1 ticks 275 at 4.2/0.0/-5.1 arm 1.33 own 0.0 mix 0.0 R;  
```

**test_room_lens** @ a0fb322f (rc=2, 211 s)
```
  [FAIL] RL2 :: a small house, a host without one: in the middle of the picture in 191 of 1522 ticks looks round at the corner by the post after 0.57 s arm 1.96 raised 0.00 side 0.62 narrow 0.6; looks round at the end wall after 1.43 s arm 0.74 raised 0.00 side 0.65 narrow 0.0; looks round at the other corner after 1.40 s arm 0.68 raised 0.00 side -0.32 narrow 0.0; looks round at the other corner after 3.35 s arm 1.06 raised 1.00 side -0.80 narrow 0.0; looks round at the other corner after 4.02 s arm 0.92 raised 1.00 side 0.47 narrow 0.0; 
  [FAIL] RL2 :: a small house, a host with its own view: in the middle of the picture in 198 of 1522 ticks looks round at the corner by the post after 0.55 s arm 2.10 raised 0.00 side 0.68 narrow 0.5; looks round at the corner by the post after 4.10 s arm 0.85 raised 0.70 side -0.05 narrow 0.0; looks round at the other corner after 1.30 s arm 0.65 raised 0.00 side 0.20 narrow 0.0; looks round at the other corner after 3.23 s arm 1.02 raised 1.00 side -0.80 narrow 0.0; looks round at the other corner after 3.90 s arm 0.92 raised 1.00 side -0.05 narrow 0.0; 
ROOM LENS: 24 checks, 2 failed
```
