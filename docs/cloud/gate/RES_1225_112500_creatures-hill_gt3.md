# Result 1225_112500_creatures-hill_gt3 (closed 20:45 UTC, by GT3; NOT RUN here: test_place_bodies_stand)

**test_place_bodies_stand: never finished by GT3, no verdict, and free.** Set aside for newer work, then the pause of 25 December; ask again on the newest commit if it is still wanted.

- branch: claude/prod-creatures-hill @ 947e173b2; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside


**PB13 is green in both runs (84 of 84 twice). One row is red: test_beast_places, 84 of 85,** `BP12 the fossil hill has its back in the rising ground, and earth lies against it behind ... -- [] ["1: 0.9"] []; 8 of 8`: its second list ("steps") has plan 1: the best floor over the ground at the back, 11.6 m behind, is a hair under the 0.9 m asked (it prints as 0.9). On 5d354ecde the suite was 85 of 85; only beast_fossils.gd is between.

The seconds of these rows are too small: the runner's clock stood while a long suite was let finish. No verdict hangs on them.

4 pass, 1 not; SCRIPT ERROR lines 0; leaks at exit: test_place_bodies_stand

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_beast_places | **red** | 9 | 2.7 | 2 |
| test_place_bodies_lane_cr | PASS | 8 | 2.9 | 2 |
| test_place_bodies_lane_cr_from_901 | PASS | 13 | 3.0 | 2 |
| test_place_bodies_stand | PASS | 72 | 4.3 | 2 |
| test_place_bodies_walk_lane_cr | PASS | 5 | 2.7 | 2 |

test_beast_places:
```
  [FAIL] BP12 the fossil hill has its back in the rising ground, and earth lies against it behind (planted: a place that does not ask lies otherwise) -- [] ["1: 0.9"] []; 8 of 8
BEAST PLACES: FAIL (84 passed, 1 failed)
```
