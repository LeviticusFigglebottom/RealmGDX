# Result 1225_071423_creatures-hill_gt10 (complete, by GT10)
- branch: claude/prod-creatures-hill @ 465678e7; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **4 pass, 1 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 1

**Taken by GT10, 07:17 UTC: test_beast_places, test_place_bodies, test_beast_lairs, test_place_bodies_walk, test_place_bodies_stand.** What is not named here is free.

**test_place_bodies (lane=cr), 82 of 84: two rows, both fossil_bed, both from this branch (84 of 84 on 76adddf5):**
- **PB1, "unknown key in_hill":** data/surfacing/bodies/cr.json has the new `in_hill`, poi_body.gd reads it, and the test's own list `KEYS` does not name it.
- **PB13, twenty seeds are twenty places: 15 of 190 pairs are one plan now** (0 on 76adddf5). The most alike went from 0.80 to 0.95, the average from 0.45 to 0.64, the yards from 0.18 to 0.38. What is new between the two is the bank of earth and turf (`_lap` in beast_fossils.gd): it is laid over the same rectangle (-11.9, -14.9 to 11.9, 2.4) whatever the plan, and the rocks were drawn in to narrower ranges beside it. So the seeds look alike from above, most likely by that bank; not proved by a run without it.
- All other kinds of the lane are green.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_beast_places | 465678e7 | pass | 86 | 2.9 | 0 |
| test_place_bodies -- lane=cr | 465678e7 | **FAIL** rc=1 | 130 | 3.1 | 0 |
| test_beast_lairs | 465678e7 | pass | 48 | 3.1 | 0 |
| test_place_bodies_walk -- lane=cr [--fixed-fps 60] | 465678e7 | pass | 78 | 2.8 | 0 |
| test_place_bodies_stand | 465678e7 | pass | 209 | 4.4 | 0 |

**test_place_bodies -- lane=cr** @ 465678e7 (rc=1, 130 s)
```
FAIL PB1 fossil_bed: its row  [unknown key in_hill]
FAIL PB13 fossil_bed: twenty seeds are twenty places  [15 of 190 pairs are one plan; most alike 0.95, on average 0.64; house alike 0.57, yard alike 0.38, 8 heights]
```
