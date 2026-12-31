# Result 1231_194943_weapons-room_gt6 (part, 1 to come, by GT6)
- branch: claude/prod-weapons-p8 @ 2485b0a3; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **0 pass, 1 red, 1 to come**; SCRIPT ERROR lines: 1; leak or orphan lines: 0

**test_room_lens cannot load on 2485b0a3:** its parent test_whole_or_gone.gd declares `hips` twice in one function (lines 191 and 207). Mended by the lane itself in 6906f475; the suite runs there now, the second row below. No verdict about the lens from the first row.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_room_lens | 2485b0a3 | **FAIL** rc=1 | 2 | 0.0 | 1 |

**test_room_lens** @ 2485b0a3 (rc=1, 2 s)
```
SCRIPT ERROR: Parse Error: Could not resolve super class inheritance from "res://actors/player/tests/test_whole_or_gone.gd".
```
