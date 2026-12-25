# Result 1225_193230_creatures-hill-d_gt3 (part, 1 to come, 20:03 UTC, by GT3)
- branch: claude/prod-creatures-yards @ f27eb3ad2; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**Still GT3's, running or waiting: test_place_bodies_stand.** Whoever takes one of these: name it in your RES file, and it leaves this list.

2 pass, 1 not; SCRIPT ERROR lines 0; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_beast_places | **red** | 69 | 3.1 | 2 |
| test_place_bodies_kinds_fossil_bed_lane_cr | PASS | 69 | 3.1 | 1 |
| test_place_bodies_walk_lane_cr | PASS | 77 | 2.9 | 2 |

test_beast_places:
```
  [FAIL] BP12 the fossil hill has its back in the rising ground, and earth lies against it behind (planted: a place that does not ask lies otherwise) -- ["0: 0.20", "1: 0.20", "2: 0.20", "3: 0.20", "4: 0.20", "7: 0.55"] [] []; 8 of 8
BEAST PLACES: FAIL (84 passed, 1 failed)
```
