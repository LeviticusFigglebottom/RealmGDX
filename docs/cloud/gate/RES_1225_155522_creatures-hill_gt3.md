# Result 1225_155522_creatures-hill_gt3 (part, 2 to come, 16:18 UTC, by GT3)
- branch: claude/prod-creatures-yards @ 0b357dbc6; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**Still GT3's, running or waiting: test_place_bodies_stand, test_place_bodies_stand.termite_cathedral.** Whoever takes one of these: name it in your RES file, and it leaves this list.

PB13 is red in ONE of the runs now, from=2101: 3 of 190 pairs are one plan, most alike 0.89; the five others are green (84 of 84 with lane=cr).

7 pass, 1 not; SCRIPT ERROR lines 0; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_beast_places | PASS | 74 | 3.1 | 1 |
| test_place_bodies_kinds_fossil_bed_lane_cr | PASS | 54 | 3.1 | 2 |
| test_place_bodies_kinds_fossil_bed_lane_cr_layouts_1_from_1301 | PASS | 53 | 3.1 | 2 |
| test_place_bodies_kinds_fossil_bed_lane_cr_layouts_1_from_1701 | PASS | 56 | 3.1 | 2 |
| test_place_bodies_kinds_fossil_bed_lane_cr_layouts_1_from_2101 | **red** | 59 | 3.1 | 2 |
| test_place_bodies_kinds_fossil_bed_lane_cr_layouts_1_from_901 | PASS | 49 | 3.1 | 2 |
| test_place_bodies_lane_cr | PASS | 117 | 3.2 | 2 |
| test_place_bodies_walk_lane_cr | PASS | 75 | 2.9 | 2 |

test_place_bodies_kinds_fossil_bed_lane_cr_layouts_1_from_2101:
```
FAIL PB13 fossil_bed: twenty seeds are twenty places  [3 of 190 pairs are one plan; most alike 0.89, on average 0.51; house alike 0.56, yard alike 0.26, 6 heights]
```
