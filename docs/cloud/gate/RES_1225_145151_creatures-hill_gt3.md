# Result 1225_145151_creatures-hill_gt3 (final, 15:03 UTC, by GT3)
- branch: claude/prod-creatures-hill @ 7ee4e9547; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**PB13 is red again, in all five runs; everything else is green** (beast_places 85 of 85, walk 43 of 43, stand 12 of 12). On b06cd6221 it was green with every one of these numbers.

| from | pairs of one plan, of 190 | most alike | house alike | yard alike |
|---|---|---|---|---|
| (default) | 3 | 0.93 | 0.69 | 0.26 |
| 901 | 3 | 0.90 | 0.63 | 0.24 |
| 1301 | 3 | 0.91 | 0.59 | 0.25 |
| 1701 | 6 | 0.89 | 0.64 | 0.25 |
| 2101 | 4 | 0.93 | 0.59 | 0.24 |

The yards are less alike than before (0.42 on 9f332eb28), the houses more (0.51 there).

3 pass, 5 not; SCRIPT ERROR lines 0; leaks at exit: test_place_bodies_stand

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_beast_places | PASS | 87 | 2.7 | 1 |
| test_place_bodies_kinds_fossil_bed_lane_cr | **red** | 69 | 2.8 | 2 |
| test_place_bodies_kinds_fossil_bed_lane_cr_layouts_1_from_1301 | **red** | 59 | 2.8 | 2 |
| test_place_bodies_kinds_fossil_bed_lane_cr_layouts_1_from_1701 | **red** | 56 | 2.8 | 2 |
| test_place_bodies_kinds_fossil_bed_lane_cr_layouts_1_from_2101 | **red** | 54 | 2.8 | 2 |
| test_place_bodies_kinds_fossil_bed_lane_cr_layouts_1_from_901 | **red** | 60 | 2.8 | 2 |
| test_place_bodies_stand | PASS | 238 | 4.1 | 2 |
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
