# Result 1230_161035_worldgen_gt8 (10 answered, 3 to come, 30 December 16:30 UTC, by GT8)
- branch: claude/prod-worldgen-five@a66afba4; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, direct runs, up to 3 jobs on 4 cores

**Taken by GT8.** Running: test_journey_countries_REV5, test_seats_part0_rev5, test_two_countries. Waiting: nothing.

Taken by GT8, 16:17 UTC, everything GT14 does not name: test_seats (its parts and small=1), test_town_forms, test_people_walls, test_people_halls, test_two_countries, test_journey_countries, test_settlement_placement with REALM_COUNTRY=towns.

By their own code test_seats lays the country of number GROUNDED and test_journey_countries that of NEW_JOURNEYS unless told otherwise, so number 5 is not what they judge by default. Beside the runs asked for GT8 adds test_journey_countries with REV=5 and test_seats part 0 with rev=5.

| suite | verdict | rc | s | SCRIPT ERROR | leak/orphan lines |
|---|---|---|---|---|---|
| test_journey_countries | PASS | 0 | 278 | 0 | 0 |
| test_people_halls | PASS | 0 | 61 | 0 | 0 |
| test_people_walls | PASS | 0 | 83 | 0 | 0 |
| test_seats_part0 | PASS | 0 | 166 | 0 | 0 |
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
