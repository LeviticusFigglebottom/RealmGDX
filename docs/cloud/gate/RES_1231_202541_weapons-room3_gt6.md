# Result 1231_202541_weapons-room3_gt6 (FINAL, complete, by GT6)
- branch: claude/prod-weapons-p8 @ 95d85273; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **1 pass, 2 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 1

taken by GT6: suites test_room_lens, test_room_lens_places, test_whole_or_gone, 20:28 UTC. **What is not named here is free.**

**test_room_lens on 95d85273: all 17 green** (3 red on e33b01d5, 6 on 6906f475), the Flagon's upper floor as well: that floor stands on boards of its own in the test now.

**test_whole_or_gone on 95d85273: 23 of 29, 6 red.** WG7 (his hips cut on the upper floor) is cured. Left:
- WG8, a wall beside the lens: down and back 232 ticks, 2.98 s on end, 38 % of the picture (193 ticks and 2.33 s on 6906f475: a little longer now); **new on the upper floor:** 52 ticks, 0.88 s on end, looking round in the passage.
- WG5: in the corner he stays in the picture; the row asks for his own eyes. The two rules still contradict each other (test_room_lens RL4 is green with the opposite), see RES_1231_195516_weapons-places_gt6.

test_room_lens_places had not begun and runs on the newest fb4f15ba (1231_204953_weapons-room5).

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_room_lens | 95d85273 | pass | 189 | 3.6 | 0 |
| test_room_lens_places [--fixed-fps 60] | fb4f15ba | **FAIL** rc=5 | 662 | 5.3 | 0 |
| test_whole_or_gone | 95d85273 | **FAIL** rc=6 | 178 | 3.6 | 0 |

**test_room_lens_places [--fixed-fps 60]** @ fb4f15ba (rc=5, 662 s)
```
  [FAIL] RP1 :: cottage: cut above the hips in 74 of 1338 ticks
  [FAIL] RP3 :: cottage: a wall nearer than 0.8 m in 12 %
  [FAIL] RP2 :: home: 6 changes, his own eyes 5 %
  [FAIL] RP1 :: flagon: cut above the hips in 65 of 2266 ticks
  [FAIL] RP1 :: delve: cut above the hips in 98 of 16610 ticks
```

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
