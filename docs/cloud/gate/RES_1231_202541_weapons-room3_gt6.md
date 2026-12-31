# Result 1231_202541_weapons-room3_gt6 (part, 1 to come, by GT6)
- branch: claude/prod-weapons-p8 @ 95d85273; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **1 pass, 1 red, 1 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

taken by GT6: suites test_room_lens, test_room_lens_places, test_whole_or_gone, 20:28 UTC. **What is not named here is free.**

**test_room_lens on 95d85273: all 17 green** (3 red on e33b01d5, 6 on 6906f475), the Flagon's upper floor as well: that floor stands on boards of its own in the test now.

**test_whole_or_gone on 95d85273: 23 of 29, 6 red.** WG7 (his hips cut on the upper floor) is cured. Left:
- WG8, a wall beside the lens: down and back 232 ticks, 2.98 s on end, 38 % of the picture (193 ticks and 2.33 s on 6906f475: a little longer now); **new on the upper floor:** 52 ticks, 0.88 s on end, looking round in the passage.
- WG5: in the corner he stays in the picture; the row asks for his own eyes. The two rules still contradict each other (test_room_lens RL4 is green with the opposite), see RES_1231_195516_weapons-places_gt6.

test_room_lens_places had not begun and runs on the newer 9536648a (1231_204024_weapons-room4); the five other suites of that request are free.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_room_lens | 95d85273 | pass | 189 | 3.6 | 0 |
| test_whole_or_gone | 95d85273 | **FAIL** rc=6 | 178 | 3.6 | 0 |

**test_whole_or_gone** @ 95d85273 (rc=6, 178 s)
```
  [FAIL] WG8 :: a host without one: 232 ticks, the worst: 2.98 s on end, 38 % of it, down and back after 2.87 s, own view 0.00, faded 0.00, arm 1.31
  [FAIL] WG5 :: a host without one: in the corner the view is his own 0.00, his hands false
  [FAIL] WG8 :: the Flagon's upper floor, a host without one: 52 ticks, the worst: 0.88 s on end, 38 % of it, looks round in the passage after 0.02 s, own view 0.00, faded 0.00, arm 2.00
  [FAIL] WG8 :: a host with its own view: 232 ticks, the worst: 2.98 s on end, 38 % of it, down and back after 2.87 s, own view 0.00, faded 0.00, arm 1.31
  [FAIL] WG5 :: a host with its own view: in the corner the view is his own 0.00, his hands false
  [FAIL] WG8 :: the Flagon's upper floor, a host with its own view: 52 ticks, the worst: 0.88 s on end, 38 % of it, looks round in the passage after 0.02 s, own view 0.00, faded 0.00, arm 2.00
WHOLE OR GONE: 29 checks, 6 failed
```
