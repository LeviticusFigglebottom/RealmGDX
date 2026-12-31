# Result 1231_213332_weapons-room7_gt9 (FINAL, complete, by GT9)
- branch: claude/prod-weapons-p8 @ 7126e1a2; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **2 pass, 1 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

**Taken by GT9, 21:36 UTC: test_room_lens, test_whole_or_gone, test_tight_camera.** What is not named here is free.

**test_whole_or_gone: nearly through.** WG8 only on the upper floor, 0.45 s on end on the way to the hero's room, 32 % of the picture (3 ticks over the limit; on d22897e2 it was four rows, up to 2.45 s). test_room_lens is green.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_room_lens | 7126e1a2 | pass | 179 | 3.5 | 0 |
| test_whole_or_gone | 7126e1a2 | **FAIL** rc=2 | 170 | 3.6 | 0 |
| test_tight_camera | 7126e1a2 | pass | 94 | 3.5 | 0 |

**test_whole_or_gone** @ 7126e1a2 (rc=2, 170 s)
```
  [FAIL] WG8 :: the Flagon's upper floor, a host without one: 3 ticks, the worst: 0.45 s on end, 32 % of it, to the hero's room after 0.33 s, own view 0.00, faded 0.00, arm 1.00
  [FAIL] WG8 :: the Flagon's upper floor, a host with its own view: 3 ticks, the worst: 0.45 s on end, 32 % of it, to the hero's room after 0.33 s, own view 0.00, faded 0.00, arm 1.00
WHOLE OR GONE: 29 checks, 2 failed
```
