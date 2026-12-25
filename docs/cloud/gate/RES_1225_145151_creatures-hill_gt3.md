# Result 1225_145151_creatures-hill_gt3 (part, 1 to come, 15:00 UTC, by GT3)
- branch: claude/prod-creatures-hill @ 7ee4e9547; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**Still GT3's, running or waiting: test_place_bodies_stand.** Whoever takes one of these: name it in your RES file, and it leaves this list.

2 pass, 5 not; SCRIPT ERROR lines 0; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_beast_places | PASS | 87 | 2.7 | 1 |
| test_place_bodies_kinds_fossil_bed_lane_cr | **red** | 69 | 2.8 | 2 |
| test_place_bodies_kinds_fossil_bed_lane_cr_layouts_1_from_1301 | **red** | 59 | 2.8 | 2 |
| test_place_bodies_kinds_fossil_bed_lane_cr_layouts_1_from_1701 | **red** | 56 | 2.8 | 2 |
| test_place_bodies_kinds_fossil_bed_lane_cr_layouts_1_from_2101 | **red** | 54 | 2.8 | 2 |
| test_place_bodies_kinds_fossil_bed_lane_cr_layouts_1_from_901 | **red** | 60 | 2.8 | 2 |
| test_place_bodies_walk_lane_cr | PASS | 77 | 2.7 | 2 |

test_place_bodies_kinds_fossil_bed_lane_cr:
```
FAIL PB13 fossil_bed: twenty seeds are twenty places  [3 of 190 pairs are one plan; most alike 0.93, on average 0.58; house alike 0.69, yard alike 0.26, 6 heights]
```

test_place_bodies_kinds_fossil_bed_lane_cr_layouts_1_from_1301:
```
FAIL PB13 fossil_bed: twenty seeds are twenty places  [3 of 190 pairs are one plan; most alike 0.90, on average 0.54; house alike 0.63, yard alike 0.24, 5 heights]
```

test_place_bodies_kinds_fossil_bed_lane_cr_layouts_1_from_1701:
```
FAIL PB13 fossil_bed: twenty seeds are twenty places  [3 of 190 pairs are one plan; most alike 0.91, on average 0.53; house alike 0.59, yard alike 0.25, 6 heights]
```

test_place_bodies_kinds_fossil_bed_lane_cr_layouts_1_from_2101:
```
FAIL PB13 fossil_bed: twenty seeds are twenty places  [6 of 190 pairs are one plan; most alike 0.89, on average 0.55; house alike 0.64, yard alike 0.25, 6 heights]
```

test_place_bodies_kinds_fossil_bed_lane_cr_layouts_1_from_901:
```
FAIL PB13 fossil_bed: twenty seeds are twenty places  [4 of 190 pairs are one plan; most alike 0.93, on average 0.53; house alike 0.59, yard alike 0.24, 6 heights]
```
