# Result 0101_042623_weapons-join2-p8_gt9 (FINAL, complete, by GT9)
- branch: claude/prod-weapons-p8-join2 @ 1a12eb20; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **4 pass, 2 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

**Taken by GT9, 04:27 UTC: test_whole_or_gone, test_room_lens, test_tight_camera, test_wall_camera, test_near_things, test_canopy_fade.** What is not named here is free.

**test_whole_or_gone and test_canopy_fade are green on the join.** test_whole_or_gone is whole for the first time: it had at least one red row on each of the lane's commits that I ran.

**test_room_lens: five red, three of them known, two came since.** RL2 twice (in the middle of the picture in 197 and 210 of 1528 ticks) and RL9 (the leaf of a door) stand on lens8 0cc82517 too, with nearly the same figures (GT6). New against that: RL3 in the small house, the lens leaps 1.70 m in one tick while he looks round at the corner by the post, and RL1 on the Flagon's upper floor, four changes where three are allowed.

**test_tight_camera: one row, TC2:** in the open 1.5 m shaft, his back to the wall, he comes or goes once under a camera that stands still.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_whole_or_gone | 1a12eb20 | pass | 172 | 3.7 | 0 |
| test_room_lens | 1a12eb20 | **FAIL** rc=5 | 215 | 3.7 | 0 |
| test_tight_camera | 1a12eb20 | **FAIL** rc=1 | 106 | 3.7 | 0 |
| test_wall_camera | 1a12eb20 | pass | 56 | 3.7 | 0 |
| test_near_things | 1a12eb20 | pass | 108 | 4.2 | 0 |
| test_canopy_fade | 1a12eb20 | pass | 42 | 3.7 | 0 |

**test_room_lens** @ 1a12eb20 (rc=5, 215 s)
```
  [FAIL] RL2 :: a small house, a host without one: in the middle of the picture in 197 of 1528 ticks looks round at the corner by the post after 0.57 s arm 0.89 raised 0.00 side 0.62 narrow 0.6; looks round at the corner by the post after 4.12 s arm 1.13 raised 1.00 side 0.47 narrow 0.0; looks round at the other corner after 1.33 s arm 0.67 raised 0.00 side -0.02 narrow 0.0; looks round at the other corner after 3.23 s arm 1.04 raised 1.00 side -0.80 narrow 0.0; looks round at the other corner after 3.90 s arm 0.92 raised 1.00 side -0.05 narrow 0.0; 
  [FAIL] RL3 :: a small house, a host without one: at most 1.70 m in a tick (looks round at the corner by the post after 0.25 s, arm 1.09 of 0.91, raised 0.00, side 1.00, by (-1.34, -0.34, 0.99))
  [FAIL] RL2 :: a small house, a host with its own view: in the middle of the picture in 210 of 1528 ticks looks round at the corner by the post after 0.55 s arm 1.96 raised 0.00 side 0.68 narrow 0.5; looks round at the corner by the post after 3.88 s arm 1.12 raised 1.00 side -0.58 narrow 0.0; looks round at the end wall after 3.30 s arm 0.87 raised 1.00 side -0.08 narrow 0.0; looks round at the other corner after 3.02 s arm 0.96 raised 1.00 side -0.40 narrow 0.9; looks round at the other corner after 3.68 s arm 0.95 raised 1.00 side -0.80 narrow 0.0; 
  [FAIL] RL9 :: the leaf of a door on its wall gives way, with a room behind it
  [FAIL] RL1 :: the Flagon's upper floor: 2399 ticks, his own eyes 5 %, 4 changes (2 while he looks round) looks round in the passage's end after 1.97 s: his eyes; looks round in the passage's end after 3.93 s: in the picture; to the merchant's room after 0.00 s: his eyes; to the merchant's room after 0.60 s: in the picture; 
ROOM LENS: 59 checks, 5 failed
```

**test_tight_camera** @ 1a12eb20 (rc=1, 106 s)
```
  [FAIL] TC2 :: 1.5 m shaft, open, his back: he came or went 1 times under a still camera
TIGHT CAMERA: 37 checks, 1 failed
```
