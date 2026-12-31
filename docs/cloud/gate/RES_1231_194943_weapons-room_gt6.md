# Result 1231_194943_weapons-room_gt6 (FINAL, complete, by GT6)
- branch: claude/prod-weapons-p8 @ 2485b0a3; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **0 pass, 2 red, 0 to come**; SCRIPT ERROR lines: 1; leak or orphan lines: 0

**test_room_lens cannot load on 2485b0a3:** its parent test_whole_or_gone.gd declares `hips` twice in one function (lines 191 and 207). Mended by the lane itself in 6906f475; the suite runs there now, the second row below. No verdict about the lens from the first row.

**test_room_lens on 6906f475: 11 of 17 checks green, 6 red, headless.** The two steady states hold (RL1: no change at all, on three walks; the lens of before made 10 and is seen, RL7). Red:
- **The Flagon's upper floor, RL2: he stands in the middle of the picture in 2584 of 2605 ticks**, where the left or right third is asked: there he is over nobody's shoulder at all. In the small house it is 219 of 1525.
- The Flagon's upper floor, RL2: he is cut in 23 ticks, looking round in the passage at 0.00 s (hips -1.01, crown -0.78, arm 4.00).
- The small house, RL3, both hosts: the lens goes 4.70 m in one tick, at 0.00 s on the way to the door. That is the very first tick of the walk, so it may be the set-up putting him there, as may the cut at 0.00 s (read off the times, not tried).
Whole output:
```
  [PASS] RL1 :: a small house, a host without one: 1525 ticks, his own eyes 0 %, 0 changes (0 while he looks round) 
  [PASS] RL2 :: a small house, a host without one: cut in 0 ticks 
  [FAIL] RL2 :: a small house, a host without one: in the middle of the picture in 219 of 1525 ticks
  [FAIL] RL3 :: a small house, a host without one: at most 4.70 m in a tick (to the door after 0.00 s)
  [PASS] RL1 :: a small house, a host with its own view: 1525 ticks, his own eyes 0 %, 0 changes (0 while he looks round) 
  [PASS] RL2 :: a small house, a host with its own view: cut in 0 ticks 
  [FAIL] RL2 :: a small house, a host with its own view: in the middle of the picture in 219 of 1525 ticks
  [FAIL] RL3 :: a small house, a host with its own view: at most 4.70 m in a tick (to the door after 0.00 s)
  [PASS] RL4 :: his back to the wall: arm 0.77, his own view 0.0, cut 0 
  [PASS] RL4 :: the lens 0.76 m from his breast
  [PASS] RL5 :: a post 1.1 m behind him: arm 2.69
       in the niche: his own view 0.0, arm 4.00, changes 0
  [PASS] RL6 :: into the niche and out: 0 changes, now 0.0
  [PASS] RL1 :: the Flagon's upper floor: 2605 ticks, his own eyes 0 %, 0 changes (0 while he looks round) 
  [FAIL] RL2 :: the Flagon's upper floor: cut in 23 ticks looks round in the passage after 0.00 s (hips -1.01, crown -0.78, arm 4.00)
  [FAIL] RL2 :: the Flagon's upper floor: in the middle of the picture in 2584 of 2605 ticks
  [PASS] RL3 :: the Flagon's upper floor: at most 0.31 m in a tick (to the hero's room after 0.67 s)
       planted: a small house: 1506 ticks, his own eyes 58 %, 10 changes (8 while he looks round) to the corner by the post after 0.50 s: his eyes; looks round at the corner by the post after 0.72 s: in the picture; looks round at the corner by the post after 1.48 s: his eyes; to the end wall after 0.37 s: in the picture; looks round at the end wall after 1.63 s: his eyes; looks round at the end wall after 4.32 s: in
  [PASS] RL7 :: planted: the lens of before is seen to change or to cut him
ROOM LENS: 17 checks, 6 failed
```

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_room_lens | 2485b0a3 | **FAIL** rc=1 | 2 | 0.0 | 1 |
| test_room_lens | 6906f475 | **FAIL** rc=6 | 188 | 3.6 | 0 |

**test_room_lens** @ 2485b0a3 (rc=1, 2 s)
```
SCRIPT ERROR: Parse Error: Could not resolve super class inheritance from "res://actors/player/tests/test_whole_or_gone.gd".
```

**test_room_lens** @ 6906f475 (rc=6, 188 s)
```
  [FAIL] RL2 :: a small house, a host without one: in the middle of the picture in 219 of 1525 ticks
  [FAIL] RL3 :: a small house, a host without one: at most 4.70 m in a tick (to the door after 0.00 s)
  [FAIL] RL2 :: a small house, a host with its own view: in the middle of the picture in 219 of 1525 ticks
  [FAIL] RL3 :: a small house, a host with its own view: at most 4.70 m in a tick (to the door after 0.00 s)
  [FAIL] RL2 :: the Flagon's upper floor: cut in 23 ticks looks round in the passage after 0.00 s (hips -1.01, crown -0.78, arm 4.00)
  [FAIL] RL2 :: the Flagon's upper floor: in the middle of the picture in 2584 of 2605 ticks
ROOM LENS: 17 checks, 6 failed
```
