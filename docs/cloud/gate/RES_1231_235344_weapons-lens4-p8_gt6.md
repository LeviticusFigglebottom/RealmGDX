# Result 1231_235344_weapons-lens4-p8_gt6 (part, 6 to come, by GT6)
- branch: claude/prod-weapons-p8 @ eb8c436b; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **0 pass, 1 red, 6 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

taken by GT6: suites test_room_lens_places, test_room_lens, test_whole_or_gone, test_tight_camera, test_wall_camera, test_near_things, test_canopy_fade, 23:54 UTC. **What is not named here is free.**

**test_room_lens on eb8c436b: 22 of 24, 2 red (4 on 0a094f28).** His own eyes are nearly gone again: 3 % of the walk in the small house (35 % before), 1 change; 6 % and 2 changes on the upper floor (9 %, 4). RL1 and RL4 are green. Left is RL2 in the small house: in the middle of the picture in 191 and 198 of 1522 ticks, at the corner by the post, the end wall and the other corner, with the arm at 0.65 to 2.1 m; the same number as on 0ab33d31 (188 and 199).

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_room_lens | eb8c436b | **FAIL** rc=2 | 219 | 3.6 | 0 |

**test_room_lens** @ eb8c436b (rc=2, 219 s)
```
  [FAIL] RL2 :: a small house, a host without one: in the middle of the picture in 191 of 1522 ticks looks round at the corner by the post after 0.57 s arm 1.96 raised 0.00 side 0.62 narrow 0.6; looks round at the end wall after 1.43 s arm 0.74 raised 0.00 side 0.65 narrow 0.0; looks round at the other corner after 1.40 s arm 0.68 raised 0.00 side -0.32 narrow 0.0; looks round at the other corner after 3.35 s arm 1.05 raised 1.00 side -0.80 narrow 0.0; looks round at the other corner after 4.02 s arm 0.92 raised 1.00 side 0.47 narrow 0.0; 
  [FAIL] RL2 :: a small house, a host with its own view: in the middle of the picture in 198 of 1522 ticks looks round at the corner by the post after 0.55 s arm 2.10 raised 0.00 side 0.68 narrow 0.5; looks round at the corner by the post after 4.10 s arm 0.85 raised 0.70 side -0.05 narrow 0.0; looks round at the other corner after 1.30 s arm 0.65 raised 0.00 side 0.20 narrow 0.0; looks round at the other corner after 3.23 s arm 1.02 raised 1.00 side -0.80 narrow 0.0; looks round at the other corner after 3.90 s arm 0.92 raised 1.00 side -0.05 narrow 0.0; 
ROOM LENS: 24 checks, 2 failed
```
