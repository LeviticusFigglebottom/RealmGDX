# Result 1231_230716_weapons-lens-p8_gt6 (part, 2 to come, by GT6)
- branch: claude/prod-weapons-p8 @ 31025fda; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **0 pass, 2 red, 2 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

taken by GT6: suites test_tall_foe_in_hall, test_room_lens, test_whole_or_gone, test_room_lens_places, 23:09 UTC. **What is not named here is free.**

**test_tall_foe_in_hall on 31025fda: 5 of 7 (3 of 7 on b9f840b9).** TF1 is green in both hosts: 0 of 24 pictures not whole, the corner too. Red is TF2 alone, 30 and 43 of 1238 ticks (99 and 101 before), 0.17 and 0.22 s on end at most. What is left is another thing than before, no longer the soles by a hair: "he is not in it" (0.55), for a moment.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_tall_foe_in_hall | 31025fda | **FAIL** rc=2 | 40 | 3.6 | 0 |
| test_whole_or_gone | 31025fda | **FAIL** rc=6 | 170 | 3.5 | 0 |

**test_tall_foe_in_hall** @ 31025fda (rc=2, 40 s)
```
  [FAIL] TF2 :: a host without one: 30 of 1238 ticks, at most 0.17 s on end ({ "soles": (0.12, -1.07), "he is not in it": (0.0, 0.55) })
  [FAIL] TF2 :: a host with its own view: 43 of 1238 ticks, at most 0.22 s on end ({ "he is not in it": (0.0, 0.55) })
TALL FOE IN HALL: 7 checks, 2 failed
```

**test_whole_or_gone** @ 31025fda (rc=6, 170 s)
```
  [FAIL] WG2 :: a host without one: 73 ticks, the worst: 0.35 m, into the corner after 0.85 s, own view 0.00, faded 0.00, arm 0.40
  [FAIL] WG4 :: a host without one: 1 ticks, the worst: 0.48 m, into the corner after 0.00 s, own view 0.00, faded 0.00, arm 0.92
  [FAIL] WG2 :: the Flagon's upper floor, a host without one: 60 ticks, the worst: 0.46 m, looks round in the passage's end after 1.55 s, own view 0.00, faded 0.00, arm 0.54
  [FAIL] WG2 :: a host with its own view: 73 ticks, the worst: 0.35 m, into the corner after 0.85 s, own view 0.00, faded 0.00, arm 0.40
  [FAIL] WG4 :: a host with its own view: 1 ticks, the worst: 0.47 m, into the corner after 0.00 s, own view 0.00, faded 0.00, arm 0.92
  [FAIL] WG2 :: the Flagon's upper floor, a host with its own view: 61 ticks, the worst: 0.46 m, looks round in the passage's end after 1.55 s, own view 0.00, faded 0.00, arm 0.54
WHOLE OR GONE: 29 checks, 6 failed
```
