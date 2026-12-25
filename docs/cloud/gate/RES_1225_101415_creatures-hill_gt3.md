# Result 1225_101415_creatures-hill_gt3 (final, 10:29 UTC, by GT3)
- branch: claude/prod-creatures-hill @ 9f332eb28; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**test_place_bodies lane=cr: 83 of 84.** `FAIL PB13 fossil_bed: twenty seeds are twenty places  [7 of 190 pairs are one plan; most alike 0.92, on average 0.61; house alike 0.51, yard alike 0.42, 5 heights]`. The other three are green (test_place_bodies_stand is fossil_bed, 12 of 12; its "SCRIPT ERROR 1" is only the wording of its row BS7).

3 pass, 1 not; SCRIPT ERROR lines 0; leaks at exit: test_place_bodies_stand

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_beast_places | PASS | 65 | 2.7 | 1 |
| test_place_bodies_lane_cr | **red** | 110 | 2.9 | 2 |
| test_place_bodies_stand | PASS | 204 | 4.3 | 1 |
| test_place_bodies_walk_lane_cr | PASS | 52 | 2.7 | 2 |

test_place_bodies_lane_cr:
```
FAIL PB13 fossil_bed: twenty seeds are twenty places  [7 of 190 pairs are one plan; most alike 0.92, on average 0.61; house alike 0.51, yard alike 0.42, 5 heights]
```
