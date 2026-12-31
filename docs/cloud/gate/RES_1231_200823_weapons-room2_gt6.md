# Result 1231_200823_weapons-room2_gt6 (part, 1 to come, by GT6)
- branch: claude/prod-weapons-p8 @ e33b01d5; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **0 pass, 1 red, 1 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

taken by GT6: suites test_room_lens, test_room_lens_places, 20:09 UTC. **What is not named here is free.**

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_room_lens | e33b01d5 | **FAIL** rc=3 | 189 | 3.6 | 0 |

**test_room_lens** @ e33b01d5 (rc=3, 189 s)
```
  [FAIL] RL2 :: the Flagon's upper floor: cut in 32 ticks looks round in the passage after 0.00 s (hips -1.01, crown -0.78, arm 4.00)
  [FAIL] RL2 :: the Flagon's upper floor: in the middle of the picture in 2575 of 2605 ticks
  [FAIL] RL3 :: the Flagon's upper floor: at most 1.89 m in a tick (looks round in the landing after 2.92 s)
ROOM LENS: 17 checks, 3 failed
```
