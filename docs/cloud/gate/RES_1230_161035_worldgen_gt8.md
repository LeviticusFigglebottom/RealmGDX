# Result 1230_161035_worldgen_gt8 (11 answered, 3 to come, 30 December 16:34 UTC, by GT8)
- branch: claude/prod-worldgen-five@a66afba4; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, direct runs, up to 3 jobs on 4 cores

**Taken by GT8.** Running: CONTROL_without_towns_test_settlement_placement, test_journey_countries_REV5, test_two_countries. Waiting: nothing.

Taken by GT8, 16:17 UTC, everything GT14 does not name: test_seats (its parts and small=1), test_town_forms, test_people_walls, test_people_halls, test_two_countries, test_journey_countries, test_settlement_placement with REALM_COUNTRY=towns.

By their own code test_seats lays the country of number GROUNDED and test_journey_countries that of NEW_JOURNEYS unless told otherwise, so number 5 is not what they judge by default. Beside the runs asked for GT8 adds test_journey_countries with REV=5 and test_seats part 0 with rev=5.

**test_settlement_placement with REALM_COUNTRY=towns: 2 red.** With the lines before them, uncut:
```
       seed 2 hamlet_3 wellfolk town: 90 buildings, misses { "taken": 2540, "street": 143, "row": 1, "outline": 34 }, 0 faults
       seed 2 hamlet_1 forgefolk town: 87 buildings, misses { "taken": 2477, "street": 328, "outline": 56, "relief": 28, "row": 2 }, 1 faults
         hamlet_1 square: 4 stalls, 6 are the least for a town
       seed 2 hamlet_2 canopy_kin town: 82 buildings, misses { "compound_castle": 1, "taken": 2294, "street": 174, "outline": 97, "relief": 3 }, 0 faults
       seed 2 hamlet_3 imperial village: 46 buildings, misses { "taken": 3030, "sight": 518, "street": 24, "outline": 150 }, 0 faults
       seed 2 hamlet_1 hearthfolk hamlet: 20 buildings, misses { "sight": 139, "taken": 229, "street": 39, "outline": 7, "wall_road": 1 }, 0 faults
       seed 2 hamlet_2 fenfolk hamlet: 19 buildings, misses { "taken": 173, "outline": 6, "sight": 69 }, 0 faults
       seed 2 hamlet_3 imperial town: 89 buildings, misses { "taken": 2294, "street": 389, "row": 11, "outline": 239 }, 0 faults
ok   21 settlements looked at
FAIL nothing loose, nothing askew: 2 faults { "way": 1, "hamlet_1": 1 }
ok   a barrel rolled into the open is caught
ok   a thing turned to the wall is caught
ok   a thing of nobody's is caught
FAIL a well in the middle of the way is caught
```
The same without REALM_COUNTRY runs beside it, to say whether the towns bring them.

| suite | verdict | rc | s | SCRIPT ERROR | leak/orphan lines |
|---|---|---|---|---|---|
| test_journey_countries | PASS | 0 | 278 | 0 | 0 |
| test_people_halls | PASS | 0 | 61 | 0 | 0 |
| test_people_walls | PASS | 0 | 83 | 0 | 0 |
| test_seats_part0 | PASS | 0 | 166 | 0 | 0 |
| test_seats_part0_rev5 | PASS | 0 | 204 | 0 | 0 |
| test_seats_part1 | PASS | 0 | 130 | 0 | 0 |
| test_seats_part2 | PASS | 0 | 147 | 0 | 0 |
| test_seats_part3 | PASS | 0 | 110 | 0 | 0 |
| test_seats_small1 | PASS | 0 | 118 | 0 | 0 |
| test_settlement_placement_towns | **FAIL** | 1 | 214 | 0 | 0 |
| test_town_forms | PASS | 0 | 47 | 0 | 0 |

**test_journey_countries** (rc=0, 278 s)
```
```

**test_people_halls** (rc=0, 61 s)
```
SUMMARY PASS
```

**test_people_walls** (rc=0, 83 s)
```
SUMMARY PASS (10 peoples)
```

**test_seats_part0** (rc=0, 166 s)
```
```

**test_seats_part0_rev5** (rc=0, 204 s)
```
```

**test_seats_part1** (rc=0, 130 s)
```
```

**test_seats_part2** (rc=0, 147 s)
```
```

**test_seats_part3** (rc=0, 110 s)
```
```

**test_seats_small1** (rc=0, 118 s)
```
```

**test_settlement_placement_towns** (rc=1, 214 s)
```
FAIL nothing loose, nothing askew: 2 faults { "way": 1, "hamlet_1": 1 }
FAIL a well in the middle of the way is caught
SUMMARY 2 FAILED
(tail)
ok   a gate with its sill a foot above the road is caught
ok   a gate with turf behind it is caught
ok   a stair across the way in is caught
ok   a missing run is caught
ok   a run a metre and a half too high is caught
SUMMARY 2 FAILED
```

**test_town_forms** (rc=0, 47 s)
```
```
