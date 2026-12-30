# Result 1230_161035_worldgen_gt8 (final, 30 December 16:45 UTC, by GT8)
- branch: claude/prod-worldgen-five@a66afba4; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, direct runs, up to 3 jobs on 4 cores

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

**The same two reds, line for line, without REALM_COUNTRY: the towns do not bring them.** The two faults are: seed 1 hamlet_1, the gate's floor 0.12 m off its road at (-59, -700); seed 2 hamlet_1, 4 stalls in the square of a town, 6 at least. The second FAIL is a plant that is not caught (a well in the middle of the way).

**What the lane may not know: test_journey_countries is green as asked, on number 3, and red on number 5: 22 faults in four of the seeds.** Bare plots, quarters open or without a way in, houses that belong to none, inns without a rail, a square of 4 stalls. Whole:
```
FAIL JC1 seed 1, country 5: 14 places, 3 faults ["settlement_hamlet_2: the plot of settlement_hamlet_2_b6 is bare (0 pieces)", "q0: open at (2485.5, -2024.9)", "settlement_hamlet_9 hamlet_9 quarter q0 forge_yard: its middle is a smith_stock, not its forge_yard"]
FAIL JC1 seed 2, country 5: 38 places, 11 faults ["q0: open at (-389.8, 483.0)", "settlement_hamlet_4: the inn settlement_hamlet_4_b6 has no hitching rail", "settlement_hamlet_12: the ring of settlement_hamlet_12_b17 is not closed", "q0: open at (753.8, 1336.4)", "q0: open at (-1530.6, -2301.8)", "settlement_hamlet_10 hamlet_10 quarter: palace settlement_hamlet_10_b0 at (2405.0, -1060.0) belongs to none", "settlement_hamlet_10 hamlet_10 quarter: barracks settlement_hamlet_10_b1 at (2390.5, -1066.0) belongs to none", "settlement_hamlet_10 hamlet_10 quarter: granary settlement_hamlet_10_b2 at (2390.5, -1054.0) belongs to none", "settlement_hamlet_13 hamlet_13 quarter: stone_keep settlement_hamlet_13_b0 at (2475.0, 1643.5) belongs to none", "settlement_hamlet_13 hamlet_13 quarter: barracks settlement_hamlet_13_b1 at (2467.5, 1658.5) belongs to none", "settlement_hamlet_13 hamlet_13 quarter: granary settlement_hamlet_13_b2 at (2480.5, 1658.5) belongs to none"]
FAIL JC1 seed 5, country 5: 15 places, 1 faults ["settlement_hamlet_4: the plot of settlement_hamlet_4_b43 is bare (0 pieces)"]
FAIL JC1 seed 6, country 5: 22 places, 7 faults ["settlement_hamlet_5: the inn settlement_hamlet_5_b12 has no hitching rail", "q0: nobody comes from its middle to the way in at (-898.7, 3322.9)", "q0: nobody comes from its middle to the way in at (-866.8, 3308.2)", "q0: open at (-3013.3, -2099.3)", "settlement_hamlet_2 hamlet_2 quarter q0 landing: no barn or posting_house or caravanserai or stabbur", "settlement_hamlet_4 hamlet_4 square: 4 stalls, 6 are the least for a town", "settlement_hamlet_9 hamlet_9 quarter q0 pens: its middle is a bench, not its tree_ring"]
```
test_seats part 0 with rev=5 is green, test_two_countries too.

**Beside REV=4: 17 faults on number 4, 22 on number 5.** New with 5:
- seed 2: settlement_hamlet_4: the inn settlement_hamlet_4_b6 has no hitching rail
- seed 2: settlement_hamlet_10 hamlet_10 quarter: palace settlement_hamlet_10_b0 at (2405.0, -1060.0) belongs to none
- seed 2: settlement_hamlet_10 hamlet_10 quarter: barracks settlement_hamlet_10_b1 at (2390.5, -1066.0) belongs to none
- seed 2: settlement_hamlet_10 hamlet_10 quarter: granary settlement_hamlet_10_b2 at (2390.5, -1054.0) belongs to none
- seed 2: settlement_hamlet_13 hamlet_13 quarter: stone_keep settlement_hamlet_13_b0 at (2475.0, 1643.5) belongs to none
- seed 2: settlement_hamlet_13 hamlet_13 quarter: barracks settlement_hamlet_13_b1 at (2467.5, 1658.5) belongs to none
- seed 2: settlement_hamlet_13 hamlet_13 quarter: granary settlement_hamlet_13_b2 at (2480.5, 1658.5) belongs to none
- seed 5: settlement_hamlet_4: the plot of settlement_hamlet_4_b43 is bare (0 pieces)
- seed 6: settlement_hamlet_5: the inn settlement_hamlet_5_b12 has no hitching rail

Gone with 5:
- seed 2: settlement_hamlet_13 hamlet_13 quarter q0 farmyard: 13 houses round it, [14.0, 24.0] is right
- seed 5: settlement_hamlet_2: q0: no way in
- seed 5: q0: nobody comes from its middle to the way in at (-1895.3, 1791.1)
- seed 5: q0: nobody comes from its middle to the way in at (-1922.2, 1817.7)

**Through.** The rest is green: test_seats in four parts and small=1, town_forms, people_walls, people_halls, two_countries, journey_countries on number 3.

| suite | verdict | rc | s | SCRIPT ERROR | leak/orphan lines |
|---|---|---|---|---|---|
| CONTROL_without_towns_test_settlement_placement | **FAIL** | 1 | 183 | 0 | 0 |
| test_journey_countries | PASS | 0 | 278 | 0 | 0 |
| test_journey_countries_REV4 | **FAIL** | 1 | 317 | 0 | 0 |
| test_journey_countries_REV5 | **FAIL** | 1 | 497 | 0 | 0 |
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
| test_two_countries | PASS | 0 | 789 | 0 | 0 |

**CONTROL_without_towns_test_settlement_placement** (rc=1, 183 s)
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

**test_journey_countries** (rc=0, 278 s)
```
```

**test_journey_countries_REV4** (rc=1, 317 s)
```
FAIL JC1 seed 1, country 4: 14 places, 3 faults ["settlement_hamlet_2: the plot of settlement_hamlet_2_b6 is bare (0 pieces)", "q0: open at (2485.5, -2024.9)", "settlement_hamlet_9 hamlet_9 quarter q0 forge_yard: its middle is a smith_stock, not its forge_yard"]
FAIL JC1 seed 2, country 4: 38 places, 5 faults ["q0: open at (-389.8, 483.0)", "settlement_hamlet_12: the ring of settlement_hamlet_12_b17 is not closed", "q0: open at (753.8, 1336.4)", "q0: open at (-1530.6, -2301.8)", "settlement_hamlet_13 hamlet_13 quarter q0 farmyard: 13 houses round it, [14.0, 24.0] is right"]
FAIL JC1 seed 5, country 4: 14 places, 3 faults ["settlement_hamlet_2: q0: no way in", "q0: nobody comes from its middle to the way in at (-1895.3, 1791.1)", "q0: nobody comes from its middle to the way in at (-1922.2, 1817.7)"]
FAIL JC1 seed 6, country 4: 22 places, 6 faults ["q0: nobody comes from its middle to the way in at (-898.7, 3322.9)", "q0: nobody comes from its middle to the way in at (-866.8, 3308.2)", "q0: open at (-3013.3, -2099.3)", "settlement_hamlet_2 hamlet_2 quarter q0 landing: no barn or posting_house or caravanserai or stabbur", "settlement_hamlet_4 hamlet_4 square: 4 stalls, 6 are the least for a town", "settlement_hamlet_9 hamlet_9 quarter q0 pens: its middle is a bench, not its tree_ring"]
JOURNEY_COUNTRIES: 4 FAILED
(tail)
FAIL JC1 seed 6, country 4: 22 places, 6 faults ["q0: nobody comes from its middle to the way in at (-898.7, 3322.9)", "q0: nobody comes from its middle to the way in at (-866.8, 3308.2)", "q0: open at (-3013.3, -2099.3)", "settlement_hamlet_2 hamlet_2 quarter q0 landing: no barn or posting_house or
ok   JC2 planted: a thing of the square in the street
ok   JC2 planted: a well taken away
ok   JC2 planted: the plot of settlement_hamlet_1_b2 stripped
ok   JC2 planted: no name board
JOURNEY_COUNTRIES: 4 FAILED
```

**test_journey_countries_REV5** (rc=1, 497 s)
```
FAIL JC1 seed 1, country 5: 14 places, 3 faults ["settlement_hamlet_2: the plot of settlement_hamlet_2_b6 is bare (0 pieces)", "q0: open at (2485.5, -2024.9)", "settlement_hamlet_9 hamlet_9 quarter q0 forge_yard: its middle is a smith_stock, not its forge_yard"]
FAIL JC1 seed 2, country 5: 38 places, 11 faults ["q0: open at (-389.8, 483.0)", "settlement_hamlet_4: the inn settlement_hamlet_4_b6 has no hitching rail", "settlement_hamlet_12: the ring of settlement_hamlet_12_b17 is not closed", "q0: open at (753.8, 1336.4)", "q0: open at (-1530.6, -2301.8)", "settlement_hamlet_10 hamlet_10 quarter: palace settlement_hamlet_10_b0 at (2405.0, -1060.0) belongs to none", "settlement_hamlet_10 hamlet_10 quarter: barracks settlement_hamlet_10_b1 at (2390.5, -1066.0) belongs to none", "settlement_hamlet_10 hamlet_10 quarter: granary settlement_hamlet_10_b2 at (2390.5, -1054.0) belongs to none", "settlement_hamlet_13 hamlet_13 quarter: stone_keep settlement_hamlet_13_b0 at (2475.0, 1643.5) belongs to none", "settlement_hamlet_13 hamlet_13 quarter: barracks settlement_hamlet_13_b1 at (2467.5, 1658.5) belongs to none", "settlement_hamlet_13 hamlet_13 quarter:
FAIL JC1 seed 5, country 5: 15 places, 1 faults ["settlement_hamlet_4: the plot of settlement_hamlet_4_b43 is bare (0 pieces)"]
FAIL JC1 seed 6, country 5: 22 places, 7 faults ["settlement_hamlet_5: the inn settlement_hamlet_5_b12 has no hitching rail", "q0: nobody comes from its middle to the way in at (-898.7, 3322.9)", "q0: nobody comes from its middle to the way in at (-866.8, 3308.2)", "q0: open at (-3013.3, -2099.3)", "settlement_hamlet_2 hamlet_2 quarter q0 landing: no barn or posting_house or caravanserai or stabbur", "settlement_hamlet_4 hamlet_4 square: 4 stalls, 6 are the least for a town", "settlement_hamlet_9 hamlet_9 quarter q0 pens: its middle is a bench, not its tree_ring"]
JOURNEY_COUNTRIES: 4 FAILED
(tail)
FAIL JC1 seed 6, country 5: 22 places, 7 faults ["settlement_hamlet_5: the inn settlement_hamlet_5_b12 has no hitching rail", "q0: nobody comes from its middle to the way in at (-898.7, 3322.9)", "q0: nobody comes from its middle to the way in at (-866.8, 3308.2)", "q0: open at (-3013.3, -2099.3)", 
ok   JC2 planted: a thing of the square in the street
ok   JC2 planted: a well taken away
ok   JC2 planted: the plot of settlement_hamlet_1_b2 stripped
ok   JC2 planted: no name board
JOURNEY_COUNTRIES: 4 FAILED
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

**test_two_countries** (rc=0, 789 s)
```
```
