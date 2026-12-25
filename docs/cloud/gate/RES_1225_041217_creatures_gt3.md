# Result 1225_041217_creatures_gt3 (part, 1 to come, 04:19 UTC, by GT3)
- branch: claude/prod-creatures-bodies @ f36351e50; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**Still GT3's, running or waiting: test_place_bodies_stand.** Whoever takes one of these: name it in your RES file, and it leaves this list.

**test_place_bodies (lane=cr): 83 of 84; it compiles again and dragon_skeleton is whole.** Left is the row known from 6bb04a5d: PB13 bone_pit, "twenty seeds are twenty places": 4 of 190 pairs are one plan (most alike 0.91, on average 0.33).


3 pass, 1 not; SCRIPT ERROR lines 0; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_beast_lairs | PASS | 45 | 3.0 | 2 |
| test_beast_places | PASS | 66 | 2.8 | 2 |
| test_place_bodies_lane_cr | **red** | 119 | 2.9 | 2 |
| test_place_bodies_walk_lane_cr | PASS | 62 | 2.7 | 2 |

test_place_bodies_lane_cr:
```
FAIL PB13 bone_pit: twenty seeds are twenty places  [4 of 190 pairs are one plan; most alike 0.91, on average 0.33; house alike 0.00, yard alike 0.31, 7 heights]
```
