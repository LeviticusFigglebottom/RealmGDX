# Result 1225_101415_creatures-hill_gt3 (part, 1 to come, 10:19 UTC, by GT3)
- branch: claude/prod-creatures-hill @ 9f332eb28; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**Still GT3's, running or waiting: test_place_bodies_stand.** Whoever takes one of these: name it in your RES file, and it leaves this list.

2 pass, 1 not; SCRIPT ERROR lines 0; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_beast_places | PASS | 65 | 2.7 | 1 |
| test_place_bodies_lane_cr | **red** | 110 | 2.9 | 2 |
| test_place_bodies_walk_lane_cr | PASS | 52 | 2.7 | 2 |

test_place_bodies_lane_cr:
```
FAIL PB13 fossil_bed: twenty seeds are twenty places  [7 of 190 pairs are one plan; most alike 0.92, on average 0.61; house alike 0.51, yard alike 0.42, 5 heights]
```
