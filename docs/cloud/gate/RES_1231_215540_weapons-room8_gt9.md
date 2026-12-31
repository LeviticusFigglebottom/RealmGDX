# Result 1231_215540_weapons-room8_gt9 (FINAL, complete, by GT9)
- branch: claude/prod-weapons-p8 @ b9f840b9; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **2 pass, 3 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

**Taken by GT9, 21:57 UTC: test_whole_or_gone, test_room_lens, test_tight_camera, test_big_foe_camera, test_wall_camera.** What is not named here is free.

**test_whole_or_gone went back again: WG2 is new.** On 7126e1a2 (room7) two rows were red, both WG8 at 0.45 s; here WG8 is 0.47 s and WG2 is red four times: he is drawn, faded 0.85 and own view 0.38, while the lens is 0.29 m (looking round on the stair) and 0.35 m (looking round in the passage) from the line of his body, where 0.5 m is asked; 21 and 18 ticks.

**test_room_lens too: green on 7126e1a2 (room7), five rows red here.** In the small house the view goes over to his own eyes 37 to 39 % of the time and changes seven times (three are allowed), and with his back to the wall it is his own view where he should be in the picture (RL4). Room7 stands better than room8 in both suites.

**test_tight_camera: green on 7126e1a2, TC1 red here.** In the 1.5 m shaft his head is drawn 0.32 to 0.42 m before the lens, own view 0.38: the same half-way state as WG2 (faded 0.85, own view 0.38), so one cause very likely.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_whole_or_gone | b9f840b9 | **FAIL** rc=6 | 166 | 3.5 | 0 |
| test_room_lens | b9f840b9 | **FAIL** rc=5 | 176 | 3.5 | 0 |
| test_tight_camera | b9f840b9 | **FAIL** rc=4 | 96 | 3.5 | 0 |
| test_big_foe_camera | b9f840b9 | pass | 60 | 3.6 | 0 |
| test_wall_camera | b9f840b9 | pass | 46 | 3.6 | 0 |

**test_whole_or_gone** @ b9f840b9 (rc=6, 166 s)
```
  [FAIL] WG2 :: a host without one: 21 ticks, the worst: 0.29 m, looks round on the stair after 0.77 s, own view 0.38, faded 0.85, arm 0.50
  [FAIL] WG2 :: the Flagon's upper floor, a host without one: 18 ticks, the worst: 0.35 m, looks round in the passage after 0.93 s, own view 0.38, faded 0.85, arm 0.60
  [FAIL] WG8 :: the Flagon's upper floor, a host without one: 5 ticks, the worst: 0.47 s on end, 38 % of it, to the hero's room after 0.53 s, own view 0.00, faded 0.00, arm 1.57
  [FAIL] WG2 :: a host with its own view: 21 ticks, the worst: 0.29 m, looks round on the stair after 0.77 s, own view 0.38, faded 0.85, arm 0.50
  [FAIL] WG2 :: the Flagon's upper floor, a host with its own view: 18 ticks, the worst: 0.35 m, looks round in the passage after 0.95 s, own view 0.38, faded 0.85, arm 0.60
  [FAIL] WG8 :: the Flagon's upper floor, a host with its own view: 4 ticks, the worst: 0.47 s on end, 38 % of it, to the hero's room after 0.53 s, own view 0.00, faded 0.00, arm 1.57
WHOLE OR GONE: 29 checks, 6 failed
```

**test_room_lens** @ b9f840b9 (rc=5, 176 s)
```
  [FAIL] RL1 :: a small house, a host without one: 1494 ticks, his own eyes 37 %, 7 changes (4 while he looks round) looks round at the corner by the post after 0.20 s: in the picture; looks round at the corner by the post after 2.75 s: his eyes; to the long wall after 0.95 s: in the picture; looks round at the end wall after 2.95 s: his eyes; to the chimney after 0.50 s: in the picture; looks round at the other corner after 2.33 s: his eyes; to the door again after 0.58 s: in the picture; 
  [FAIL] RL1 :: a small house, a host with its own view: 1494 ticks, his own eyes 39 %, 7 changes (4 while he looks round) looks round at the corner by the post after 0.20 s: in the picture; looks round at the corner by the post after 2.75 s: his eyes; to the long wall after 0.95 s: in the picture; looks round at the end wall after 2.95 s: his eyes; to the chimney after 0.50 s: in the picture; looks round at the other corner after 1.75 s: his eyes; to the door again after 0.58 s: in the picture; 
  [FAIL] RL2 :: a small house, a host with its own view: in the middle of the picture in 158 of 1494 ticks
  [FAIL] RL4 :: his back to the wall: arm 0.50, his own view 1.0, cut 0 
  [FAIL] RL1 :: the Flagon's upper floor: 2467 ticks, his own eyes 13 %, 4 changes (2 while he looks round) looks round in the passage after 1.08 s: his eyes; to the drovers' room after 0.23 s: in the picture; looks round in the passage's end after 2.47 s: his eyes; to Marta's room after 0.40 s: in the picture; 
ROOM LENS: 17 checks, 5 failed
```

**test_tight_camera** @ b9f840b9 (rc=4, 96 s)
```
  [FAIL] TC1 :: 1.5 m shaft, open, his back: nearest drawn head 0.42 m (yaw 0 pitch -0.9 arm 0.63 his own view 0.38), not drawn in 24 of 24 looks
  [FAIL] TC1 :: 1.5 m shaft, open, his face: nearest drawn head 0.32 m (yaw 0 pitch -0.9 arm 0.62 his own view 0.38), not drawn in 24 of 24 looks
  [FAIL] TC1 :: 1.5 m shaft, indoors, his back: nearest drawn head 0.40 m (yaw 0 pitch -0.3 arm 0.54 his own view 0.38), not drawn in 16 of 24 looks
  [FAIL] TC1 :: 1.5 m shaft, indoors, his face: nearest drawn head 0.34 m (yaw 0 pitch -0.3 arm 0.58 his own view 0.38), not drawn in 16 of 24 looks
TIGHT CAMERA: 37 checks, 4 failed
```
