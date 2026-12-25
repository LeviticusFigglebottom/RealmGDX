# Result 1225_102607_creatures-hill_gt3 (part, 1 to come, 10:33 UTC, by GT3)
- branch: claude/prod-creatures-hill @ 0ce26e182; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**Still GT3's, running or waiting: test_place_bodies_stand.** Whoever takes one of these: name it in your RES file, and it leaves this list.

Answers 1225_102516 too (same commit, same list); 1225_102342 (981892ddb) is an older commit of the branch and is not run.

1 pass, 3 not; SCRIPT ERROR lines 0; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_beast_places | **red** | 70 | 2.7 | 2 |
| test_place_bodies_lane_cr | **red** | 118 | 2.9 | 2 |
| test_place_bodies_lane_cr_from_901 | **red** | 120 | 2.9 | 2 |
| test_place_bodies_walk_lane_cr | PASS | 64 | 2.7 | 2 |

test_beast_places:
```
  [FAIL] BP12 the fossil hill has its back in the rising ground, and earth lies against it behind (planted: a place that does not ask lies otherwise) -- [] [] ["5: earth before the bones", "21: earth before the bones"]; 8 of 8
BEAST PLACES: FAIL (84 passed, 1 failed)
```

test_place_bodies_lane_cr:
```
FAIL PB13 fossil_bed: twenty seeds are twenty places  [3 of 190 pairs are one plan; most alike 0.90, on average 0.58; house alike 0.51, yard alike 0.41, 5 heights]
```

test_place_bodies_lane_cr_from_901:
```
FAIL PB13 fossil_bed: twenty seeds are twenty places  [3 of 190 pairs are one plan; most alike 0.88, on average 0.55; house alike 0.49, yard alike 0.39, 7 heights]
```
