# Result 1231_194943_weapons-room_gt6 (complete, by GT6)
- branch: claude/prod-weapons-p8 @ 2485b0a3; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **0 pass, 2 red, 0 to come**; SCRIPT ERROR lines: 1; leak or orphan lines: 0

**test_room_lens cannot load on 2485b0a3:** its parent test_whole_or_gone.gd declares `hips` twice in one function (lines 191 and 207). Mended by the lane itself in 6906f475; the suite runs there now, the second row below. No verdict about the lens from the first row.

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
