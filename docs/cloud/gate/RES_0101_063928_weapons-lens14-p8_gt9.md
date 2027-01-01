# Result 0101_063928_weapons-lens14-p8_gt9 (FINAL, complete, by GT9)
- branch: claude/prod-weapons-p8 @ a959c466; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **0 pass, 2 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

**Taken by GT9, 06:42 UTC: test_whole_or_gone, test_room_lens.** What is not named here is free.

**test_whole_or_gone: WG8 and WG2 are green now; two rows of WG4,** one tick each: the lens leaps 0.69 and 0.55 m (0.45 allowed) while he looks round at the end of the passage, 1.45 s in.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_whole_or_gone | a959c466 | **FAIL** rc=2 | 172 | 3.6 | 0 |
| test_room_lens | a959c466 | **FAIL** rc=6 | 345 | 3.6 | 0 |

**test_whole_or_gone** @ a959c466 (rc=2, 172 s)
```
  [FAIL] WG4 :: the Flagon's upper floor, a host without one: 1 ticks, the worst: 0.69 m, looks round in the passage's end after 1.45 s, own view 0.00, faded 0.00, arm 0.89
  [FAIL] WG4 :: the Flagon's upper floor, a host with its own view: 1 ticks, the worst: 0.55 m, looks round in the passage's end after 1.45 s, own view 0.00, faded 0.00, arm 0.90
WHOLE OR GONE: 29 checks, 2 failed
```

**test_room_lens** @ a959c466 (rc=6, 345 s)
```
  [FAIL] RL1 :: a small house, a host without one: 1503 ticks, his own eyes 2 %, 3 changes (2 while he looks round) to the corner by the post after 0.32 s: in the picture; looks round at the end wall after 2.97 s: his eyes; looks round at the end wall after 3.37 s: in the picture; 
  [FAIL] RL1 :: a small house, a host with its own view: 1503 ticks, his own eyes 2 %, 3 changes (2 while he looks round) to the corner by the post after 0.32 s: in the picture; looks round at the end wall after 2.97 s: his eyes; looks round at the end wall after 3.37 s: in the picture; 
  [FAIL] RL3 :: a small house, a host with its own view: at most 1.37 m in a tick (looks round at the corner by the post after 0.25 s, arm 1.09 of 3.30, raised 0.00, side 1.00, by (-1.1, -0.27, 0.78))
  [FAIL] RL3 :: the Flagon's upper floor: at most 0.69 m in a tick (looks round in the passage's end after 1.45 s, arm 0.89 of 2.38, raised 0.00, side -1.00, by (-0.23, -0.14, -0.64))
  [FAIL] RL7 :: planted: room that counts while he turns is seen, 0 changes upstairs
  [FAIL] RL7 :: planted: a lens that hears late of the post is seen to leap, 0.37 m (to the door again after 0.30 s, arm 2.20 of 2.14, raised 0.00, side 1.00, by (0.04, -0.08, 0.36))
ROOM LENS: 62 checks, 6 failed
```
