# Result 1225_145413_creatures-hill_gt3 (final, 15:41 UTC, by GT3)
- branch: claude/prod-creatures-yards @ d6361649f; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**Red here as on 7ee4e9547: PB13** (pairs of one plan, the same numbers from start 0 and 901), and one more that is green there: **test_beast_places BP12**, 84 of 85: `the fossil hill has its back in the rising ground, and earth lies against it behind ... -- ["0: 0.20", "1: 0.20", "2: 0.20", "3: 0.20", "4: 0.20", "7: 0.55"] [] []; 8 of 8`.
**test_place_bodies_stand (fossil_bed) is red too, 11 of 13:** `BS11 at a trot the key reins in and asks; the next one sets him down`, he is asked "Dismount at the fossil bed" but the row is not satisfied (0.0 m/s); `BS9 from the saddle he reads where he is`: no text.

1 pass, 7 not; SCRIPT ERROR lines 0; leaks at exit: test_place_bodies_stand

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_beast_places | **red** | 70 | 3.1 | 0 |
| test_place_bodies_kinds_fossil_bed_lane_cr | **red** | 55 | 3.1 | 1 |
| test_place_bodies_kinds_fossil_bed_lane_cr_layouts_1_from_1301 | **red** | 46 | 3.1 | 2 |
| test_place_bodies_kinds_fossil_bed_lane_cr_layouts_1_from_1701 | **red** | 44 | 3.1 | 2 |
| test_place_bodies_kinds_fossil_bed_lane_cr_layouts_1_from_2101 | **red** | 44 | 3.1 | 2 |
| test_place_bodies_kinds_fossil_bed_lane_cr_layouts_1_from_901 | **red** | 47 | 3.1 | 2 |
| test_place_bodies_stand | **red** | 172 | 4.8 | 2 |
| test_place_bodies_walk_lane_cr | PASS | 61 | 2.9 | 2 |

test_beast_places:
```
  [FAIL] BP12 the fossil hill has its back in the rising ground, and earth lies against it behind (planted: a place that does not ask lies otherwise) -- ["0: 0.20", "1: 0.20", "2: 0.20", "3: 0.20", "4: 0.20", "7: 0.55"] [] []; 8 of 8
BEAST PLACES: FAIL (84 passed, 1 failed)
```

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

test_place_bodies_stand:
```
FAIL BS11 fossil_bed at a trot the key reins in and asks; the next one sets him down  ['[@interact] Rein in at the fossil bed' -> '[@interact] Dismount at the fossil bed', 0.0 m/s]
FAIL BS9 fossil_bed from the saddle he reads where he is  ['']
PASS BS7 no SCRIPT ERROR; never through the floor  [0 [] falls 0; { "built": 18, "dropped": 14, "make_ms_max": 2442.76, "set_ms_max": 26.858, "faces": 30304 }]
```
