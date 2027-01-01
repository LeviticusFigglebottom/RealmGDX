# Result 0101_045551_weapons-lens13-p8_gt6 (FINAL, complete, by GT6)
- branch: claude/prod-weapons-p8 @ 308e8708; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **0 pass, 2 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

taken by GT6: suites test_room_lens, test_room_lens_places, probe_home_lens, test_whole_or_gone, 04:56 UTC. **What is not named here is free.**

probe_home_lens: superseded by 0101_050310_weapons-trace13-p8, where GT6 has it.

(The lens is out of this build; these are for the batch after. 308e8708.)
- **test_room_lens: RL2, "in the middle of the picture" in the small house, is green for the first time** (191 and 198 of 1522 ticks since a0fb322f), RL9 too. New red: RL3, the lens jumps at most 1.70 m in one tick, looking round at the corner by the post after 0.25 s, and 1.04 m on the Flagon's upper floor (57 of 59 green).
- **test_whole_or_gone: 27 of 29.** WG4, the Flagon's upper floor: one tick in each of two hosts (the passage's end, after 0.98 s: own view 0, faded 0, arm 0.89).

test_room_lens_places: superseded by 0101_063928_weapons-lens14-p8; not taken there, so FREE.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_room_lens | 308e8708 | **FAIL** rc=2 | 230 | 3.5 | 0 |
| test_whole_or_gone | 308e8708 | **FAIL** rc=2 | 195 | 3.5 | 0 |

**test_room_lens** @ 308e8708 (rc=2, 230 s)
```
  [FAIL] RL3 :: a small house, a host without one: at most 1.70 m in a tick (looks round at the corner by the post after 0.25 s, arm 1.09 of 0.91, raised 0.00, side 1.00, by (-1.34, -0.34, 0.99))
  [FAIL] RL3 :: the Flagon's upper floor: at most 1.04 m in a tick (looks round in the passage's end after 0.98 s, arm 0.89 of 2.38, raised 0.00, side 1.00, by (-0.37, -0.21, -0.95))
ROOM LENS: 59 checks, 2 failed
```

**test_whole_or_gone** @ 308e8708 (rc=2, 195 s)
```
  [FAIL] WG4 :: the Flagon's upper floor, a host without one: 1 ticks, the worst: 1.03 m, looks round in the passage's end after 0.98 s, own view 0.00, faded 0.00, arm 0.89
  [FAIL] WG4 :: the Flagon's upper floor, a host with its own view: 1 ticks, the worst: 0.51 m, looks round in the passage's end after 0.97 s, own view 0.00, faded 0.00, arm 0.93
WHOLE OR GONE: 29 checks, 2 failed
```
