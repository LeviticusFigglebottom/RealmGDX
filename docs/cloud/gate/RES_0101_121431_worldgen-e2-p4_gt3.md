# Result 0101_121431_worldgen-e2-p4_gt3 (FINAL, 12:59 UTC, by GT3)
- branch: claude/prod-worldgen-five-try49-p4 @ fdab99e19; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

```

```

**GT3's six on fdab99e197: test_hamlets_whole, test_settlement_people, test_seats, test_quarters, test_house_trades GREEN; test_town_duties RED**: five villages of seed 1 (fjordfolk, clanfolk, wellfolk, canopy_kin, forgefolk) have no stable. **On 19b49d40fc, the branch without the switch, the same suite is GREEN, so number 5 brings it. FINAL.** The whole output of each stands below.

**Every line, whole, of the runs that have ended:**

test_hamlets_whole
```
ok   75 places with 231 homes, seeds [1, 2, 4, 5, 6], climates ["temperate", "frozen", "hot"]
ok   no home stands outside its place's outline []
ok   the audit finds no fault in any of them []
SUMMARY PASS
```

test_house_trades
```
PASS HT7 70 trades, each with its room  [[]]
PASS HT1 old_empire:1: 172 homes have a trade of their quarter
PASS HT2 old_empire:1: 0 of them have one next door that does the same
PASS HT3 old_empire:1: Fenothas has 26 trades in 84 homes  [[]]
PASS HT4 old_empire:1: none too often  [[]]
PASS HT5 old_empire:1: a keeper in every house, 3 of 172 with nobody at its trade  [[]]
     Fenothas { "scribe": 6, "spice_seller": 4, "cloth_seller": 1, "scales_keeper": 4, "farrier": 2, "ploughman": 2, "wood_carver": 9, "rope_maker": 2, "spinner": 4, "painter": 1, "beekeeper": 2, "shepherd": 8, "carter": 6, "storyteller": 2, "herb_woman": 6, "baker_woman": 5, "dairy": 2, "cook": 1, "saddler": 4, "musician": 1, "thatcher": 2, "fish_smoker": 1, "healer": 2, "wheelwright": 1, "rug_weaver": 2, "stitcher": 4 }
PASS HT6 old_empire:1: twice the same
PASS P1 planted: a town of seamstresses is seen
PASS HT6 a country of number 3 has none
test_house_trades: PASS
```

test_quarters
```
ok   seed 1 has 15 places
ok   seed 1 hamlet_1 is one quarter: ["saw_yard, clearing"]
ok   seed 1 hamlet_1: no fault []
ok   planted: 'stand in one another' is seen
ok   planted: 'no way in' is seen
ok   planted: 'without a field' is seen
ok   planted: 'nothing common' is seen
ok   planted: 'belongs to none' is seen
ok   planted: 'houses round it' is seen
ok   planted: a yard on a shelf is seen
ok   planted: a jetty five metres short is seen
ok   planted: a field no way comes to is seen
ok   planted: a yard no way comes to is seen
ok   planted: a mill far from water and wind is seen
ok   this country has water
ok   planted: a house in the river is seen
ok   planted: a field in the river is seen
ok   seed 1 hamlet_2 is one quarter: ["fold, fields"]
ok   seed 1 hamlet_2: no fault []
ok   seed 1 hamlet_3 is one quarter: ["pilgrims_close, goose"]
ok   seed 1 hamlet_3: no fault []
ok   seed 1 hamlet_4 is one quarter: ["farmyard, fields"]
ok   seed 1 hamlet_4: no fault []
ok   seed 1 hamlet_4: a field begins 3.0 m from the road
ok   seed 1 hamlet_4: a field begins 2.9 m from the road
ok   seed 1 hamlet_4: a field begins 3.0 m from the road
ok   seed 1 hamlet_5 is one quarter: ["orchard_yard, fields"]
ok   seed 1 hamlet_5: no fault []
ok   seed 1 hamlet_6 is one quarter: ["forge_yard, fields"]
ok   seed 1 hamlet_6: no fault []
ok   seed 1 hamlet_7 is one quarter: ["landing, bank"]
ok   seed 1 hamlet_7: no fault []
ok   seed 1 hamlet_8 is one quarter: ["pit_head, climb"]
ok   seed 1 hamlet_8: no fault []
ok   seed 1 hamlet_9 is one quarter: ["forge_yard, climb"]
ok   seed 1 hamlet_9: no fault []
ok   seed 1 hamlet_10 is one quarter: ["mill_yard, knoll"]
ok   seed 1 hamlet_10: no fault []
ok   seed 1 hamlet_10: a field begins 3.0 m from the road
ok   seed 1 hamlet_10: a field begins 3.0 m from the road
ok   seed 1 hamlet_11 is one quarter: ["forge_yard, fields"]
ok   seed 1 hamlet_11: no fault []
ok   seed 1 hamlet_12 is one quarter: ["saw_yard, round"]
ok   seed 1 hamlet_12: no fault []
ok   seed 1 hamlet_13 is one quarter: ["pit_head, climb"]
ok   seed 1 hamlet_13: no fault []
ok   seed 1 hamlet_14 is one quarter: ["mill_yard, knoll"]
ok   seed 1 hamlet_14: no fault []
ok   seed 1 hamlet_14: a field begins 2.9 m from the road
ok   seed 1 hamlet_14: a field begins 3.0 m from the road
ok   seed 1 hamlet_15 is one quarter: ["hide_yard, goose"]
ok   seed 1 hamlet_15: no fault []
ok   seed 1 planned twice is the same
ok   seed 3 has 34 places
ok   seed 3 hamlet_1 is one quarter: ["mill_yard, knoll"]
ok   seed 3 hamlet_1: no fault []
ok   seed 3 hamlet_1: a field begins 3.0 m from the road
ok   seed 3 hamlet_1: a field begins 3.0 m from the road
ok   seed 3 hamlet_2 is one quarter: ["forge_yard, fields"]
ok   seed 3 hamlet_2: no fault []
ok   seed 3 hamlet_3 is one quarter: ["fold, fields"]
ok   seed 3 hamlet_3: no fault []
ok   seed 3 hamlet_4 is one quarter: ["farmyard, fields"]
ok   seed 3 hamlet_4: no fault []
ok   seed 3 hamlet_4: a field begins 2.8 m from the road
ok   seed 3 hamlet_4: a field begins 2.9 m from the road
ok   seed 3 hamlet_4: a field begins 3.0 m from the road
ok   seed 3 hamlet_5 is one quarter: ["market_green, through"]
ok   seed 3 hamlet_5: no fault []
ok   seed 3 hamlet_6 is one quarter: ["hide_yard, goose"]
ok   seed 3 hamlet_6: no fault []
ok   seed 3 hamlet_7 is one quarter: ["forge_yard, round"]
ok   seed 3 hamlet_7: no fault []
ok   seed 3 hamlet_8 is one quarter: ["pit_head, clearing"]
ok   seed 3 hamlet_8: no fault []
ok   seed 3 hamlet_9 is one quarter: ["forge_yard, round"]
ok   seed 3 hamlet_9: no fault []
ok   seed 3 hamlet_10 is one quarter: ["mill_yard, knoll"]
ok   seed 3 hamlet_10: no fault []
ok   seed 3 hamlet_10: a field begins 3.0 m from the road
ok   seed 3 hamlet_10: a field begins 3.0 m from the road
ok   seed 3 hamlet_11 is one quarter: ["saw_yard, clearing"]
ok   seed 3 hamlet_11: no fault []
ok   seed 3 hamlet_12 is one quarter: ["fold, goose"]
ok   seed 3 hamlet_12: no fault []
ok   seed 3 hamlet_13 is one quarter: ["post, street"]
ok   seed 3 hamlet_13: no fault []
ok   seed 3 hamlet_14 is one quarter: ["orchard_yard, goose"]
ok   seed 3 hamlet_14: no fault []
ok   seed 3 hamlet_15 is one quarter: ["posting_yard, fields"]
ok   seed 3 hamlet_15: no fault []
ok   seed 3 hamlet_16 is one quarter: ["farmyard, fields"]
ok   seed 3 hamlet_16: no fault []
ok   seed 3 hamlet_16: a field begins 3.3 m from the road
ok   seed 3 hamlet_16: a field begins 3.0 m from the road
ok   seed 3 hamlet_16: a field begins 3.0 m from the road
ok   seed 3 hamlet_17 is one quarter: ["landing, bank"]
ok   seed 3 hamlet_17: no fault []
ok   seed 3 hamlet_18 is one quarter: ["burners, clearing"]
ok   seed 3 hamlet_18: no fault []
ok   seed 3 hamlet_19 is one quarter: ["pit_head, clearing"]
ok   seed 3 hamlet_19: no fault []
ok   seed 3 hamlet_20 is one quarter: ["saw_yard, clearing"]
ok   seed 3 hamlet_20: no fault []
ok   seed 3 hamlet_21 is one quarter: ["mill_yard, knoll"]
ok   seed 3 hamlet_21: no fault []
ok   seed 3 hamlet_21: a field begins 3.0 m from the road
ok   seed 3 hamlet_21: a field begins 3.0 m from the road
ok   seed 3 hamlet_22 is one quarter: ["mill_yard, knoll"]
ok   seed 3 hamlet_22: no fault []
ok   seed 3 hamlet_22: a field begins 3.0 m from the road
ok   seed 3 hamlet_22: a field begins 3.0 m from the road
ok   seed 3 hamlet_23 is one quarter: ["saw_yard, clearing"]
ok   seed 3 hamlet_23: no fault []
ok   seed 3 hamlet_24 is one quarter: ["pit_head, climb"]
ok   seed 3 hamlet_24: no fault []
ok   seed 3 hamlet_25 is one quarter: ["fold, fields"]
ok   seed 3 hamlet_25: no fault []
ok   seed 3 hamlet_26 is one quarter: ["burners, clearing"]
ok   seed 3 hamlet_26: no fault []
ok   seed 3 hamlet_27 is one quarter: ["farmyard, fields"]
ok   seed 3 hamlet_27: no fault []
ok   seed 3 hamlet_27: a field begins 3.0 m from the road
ok   seed 3 hamlet_27: a field begins 3.0 m from the road
ok   seed 3 hamlet_27: a field begins 3.0 m from the road
ok   seed 3 hamlet_28 is one quarter: ["burners, clearing"]
ok   seed 3 hamlet_28: no fault []
ok   seed 3 hamlet_29 is one quarter: ["pilgrims_close, goose"]
ok   seed 3 hamlet_29: no fault []
ok   seed 3 hamlet_30 is one quarter: ["fold, goose"]
ok   seed 3 hamlet_30: no fault []
ok   seed 3 hamlet_31 is one quarter: ["pit_head, clearing"]
ok   seed 3 hamlet_31: no fault []
ok   seed 3 hamlet_32 is one quarter: ["pit_head, climb"]
ok   seed 3 hamlet_32: no fault []
ok   seed 3 hamlet_33 is one quarter: ["pens, goose"]
ok   seed 3 hamlet_33: no fault []
ok   seed 3 hamlet_34 is one quarter: ["pit_head, climb"]
ok   seed 3 hamlet_34: no fault []
ok   seed 4 has 17 places
ok   seed 4 hamlet_1 is one quarter: ["mill_yard, knoll"]
ok   seed 4 hamlet_1: no fault []
ok   seed 4 hamlet_1: a field begins 3.0 m from the road
ok   seed 4 hamlet_1: a field begins 3.0 m from the road
ok   seed 4 hamlet_2 is one quarter: ["pit_head, clearing"]
ok   seed 4 hamlet_2: no fault []
ok   seed 4 hamlet_3 is one quarter: ["landing, bank"]
ok   seed 4 hamlet_3: no fault []
ok   seed 4 hamlet_4 is one quarter: ["forge_yard, fields"]
ok   seed 4 hamlet_4: no fault []
ok   seed 4 hamlet_5 is one quarter: ["posting_yard, through"]
ok   seed 4 hamlet_5: no fault []
ok   seed 4 hamlet_6 is one quarter: ["burners, clearing"]
ok   seed 4 hamlet_6: no fault []
ok   seed 4 hamlet_7 is one quarter: ["post, street"]
ok   seed 4 hamlet_7: no fault []
ok   seed 4 hamlet_8 is one quarter: ["farmyard, fields"]
ok   seed 4 hamlet_8: no fault []
ok   seed 4 hamlet_8: a field begins 3.0 m from the road
ok   seed 4 hamlet_8: a field begins 3.0 m from the road
ok   seed 4 hamlet_8: a field begins 3.0 m from the road
ok   seed 4 hamlet_9 is one quarter: ["fold, goose"]
ok   seed 4 hamlet_9: no fault []
ok   seed 4 hamlet_10 is one quarter: ["orchard_yard, goose"]
ok   seed 4 hamlet_10: no fault []
ok   seed 4 hamlet_11 is one quarter: ["burners, clearing"]
ok   seed 4 hamlet_11: no fault []
ok   seed 4 hamlet_12 is one quarter: ["hide_yard, goose"]
ok   seed 4 hamlet_12: no fault []
ok   seed 4 hamlet_13 is one quarter: ["posting_yard, fields"]
ok   seed 4 hamlet_13: no fault []
ok   seed 4 hamlet_14 is one quarter: ["burners, clearing"]
ok   seed 4 hamlet_14: no fault []
ok   seed 4 hamlet_15 is one quarter: ["pit_head, clearing"]
ok   seed 4 hamlet_15: no fault []
ok   seed 4 hamlet_16 is one quarter: ["pens, fields"]
ok   seed 4 hamlet_16: no fault []
ok   seed 4 hamlet_17 is one quarter: ["hide_yard, goose"]
ok   seed 4 hamlet_17: no fault []
ok   5 farms have 15 fields
ok   a hamlet that is a farmyard has a name of its own beside its village and a ground
ok   a hamlet that is a mill_yard has a name of its own beside its village and a ground
ok   a hamlet that is a landing has a name of its own beside its village and a ground
ok   a hamlet that is a saw_yard has a name of its own beside its village and a ground
ok   a hamlet that is a burners has a name of its own beside its village and a ground
ok   a hamlet that is a pit_head has a name of its own beside its village and a ground
ok   a hamlet that is a forge_yard has a name of its own beside its village and a ground
ok   a hamlet that is a fold has a name of its own beside its village and a ground
ok   a hamlet that is a posting_yard has a name of its own beside its village and a ground
ok   a hamlet that is a orchard_yard has a name of its own beside its village and a ground
ok   a hamlet that is a salt_pans has a name of its own beside its village and a ground
ok   a hamlet that is a pilgrims_close has a name of its own beside its village and a ground
ok   a hamlet that is a post has a name of its own beside its village and a ground
ok   a hamlet that is a pens has a name of its own beside its village and a ground
ok   a hamlet that is a hide_yard has a name of its own beside its village and a ground
QUARTERS: PASS
```

test_seats
```
  hearthfolk: 264 houses, seat [P: (-38.0, -766.0), S: (56.0, 52.0)], misses { "taken": 4642, "street": 1460, "outline": 91, "row": 16, "wet": 38, "wall_wet": 1 }
  fjordfolk: 253 houses, seat [P: (-418.0, -432.0), S: (60.0, 60.0)], misses { "street": 850, "taken": 5295, "relief": 26, "outline": 31 }
  imperial: 218 houses, seat [P: (-180.0, 452.0), S: (60.0, 56.0)], misses { "street": 1617, "taken": 5155, "outline": 108, "relief": 27, "row": 10 }
  clanfolk: 230 houses, seat [P: (-37.0, -777.0), S: (64.0, 64.0)], misses { "taken": 6769, "street": 1107, "outline": 197, "wet": 25, "wall_wet": 1 }
  fenfolk: 221 houses, seat [P: (-447.0, -227.0), S: (60.0, 52.0)], misses { "taken": 4842, "street": 1354, "relief": 4, "row": 13, "outline": 127 }
  wellfolk: 252 houses, seat [P: (-185.0, 456.0), S: (60.0, 48.0)], misses { "street": 630, "taken": 3762, "outline": 46, "relief": 9, "row": 31, "wall_wet": 1 }
  steppe_riders: 212 houses, seat [P: (-20.0, -765.0), S: (60.0, 60.0)], misses { "taken": 6523, "street": 1040, "outline": 132, "wet": 6 }
  canopy_kin: 236 houses, seat [P: (-418.0, -432.0), S: (60.0, 60.0)], misses { "street": 726, "taken": 5643, "relief": 30, "outline": 55 }
  hedgefolk: 215 houses, seat [P: (-181.0, 444.0), S: (62.0, 62.0)], misses { "street": 1404, "taken": 5286, "outline": 111, "row": 26, "relief": 23 }
  forgefolk: 234 houses, seat [P: (-40.0, -757.0), S: (60.0, 44.0)], misses { "taken": 4097, "street": 674, "outline": 76, "row": 33, "wet": 44 }
PASS SE1 10 of 10 seats
PASS SE2 10 of 10 seats
PASS SE3 10 of 10 seats
PASS SE4 10 of 10 seats
PASS SE6 10 of 10 seats
PASS SE8 10 of 10 seats
PASS SE5 ten lines of wall and ten halls  [20]
PASS SE7 a town is laid as it was  [2]
PASS planted the seat they are planted in has none of its own  [[]]
PASS planted a gap in the wall is seen
PASS planted a wall across the gates is seen
PASS planted arms inside a house are seen
PASS planted a seat without its hall is seen
PASS planted a second castle is seen
PASS planted the poor at the castle's foot are seen
PASS planted the common ward is seen
test_seats: PASS
```

test_settlement_people
```
ok   the design has settlements
ok   cast is deterministic (same hash twice), 150 residents over 3 valleys
ok   every home building has a household, but for the few that are for sale
ok   every work building has at least one worker
ok   every place has its trade's own workplace 
ok   every schedule place exists in the record; every resident is named and housed
ok   every inn offers a bed (15 inns)
ok   stalls sell only the settlement's goods and name their price source
ok   talk gives 4 to 8 finished lines, repeatable
ok   talk names the nearest neighbour (by name or trade and direction)
ok   notables are placed with their Chronicle person id and name
ok   the first notable takes the first home
ok   notables change the cast
ok   an inn gets an innkeeper household and a bed service
talk sample: ["Strangers are welcome at the fold. Strangers who come back are welcome at the fire.", "Past the ridge you will find the river folk to the north. Good fish comes from there, and poor manners.", "Good harvests have been kind to this place; the granaries are fat and the lamps are many.", "My cousin married into the timber folk to the south-west. We do not speak of it at table.", "A light was seen on the old road last night, going nowhere in no hurry.", "They say this place lives by wool and cloth, and will say it twice if you do not stop them.", "The old ones say this place was settled for wool and cloth, and for nothing else; they were wrong, but only just.", "Our cloth is fair, and our word fairer. Ask anyone. Ask twice, if you like."]
resident sample: Lachlan Torbeg commoner [[0, "home", "settlement_hamlet_1_b4"], [10, "centre", "notice_board"], [13, "home", "settlement_hamlet_1_b4"], [18, "inn", "settlement_hamlet_1_b0"], [21, "home", "settlement_hamlet_1_b4"]]
ok   fallback prices differ between trades (cloth vs timber)
ok   a settlement's own goods are cheaper (cloth 0.81 < ale 1.10)
ok   Chronicle prices win when given
ok   lod follows a viewer position
ok   lod: any viewer counts, none is far
ok   cast of every settlement of a valley: 7.0 ms (limit 50)
PASS
SUMMARY 20/20
```

test_town_duties
```
ok   20 villages and towns of 10 peoples
FAIL each has all its duties; lacking 5: ["fjordfolk village of seed 1: stable", "clanfolk village of seed 1: stable", "wellfolk village of seed 1: stable", "canopy_kin village of seed 1: stable", "forgefolk village of seed 1: stable"]
ok   a smithy, a watch and a stable are built in each; not in 0: []
ok   each door is by a street; not 0: []
ok   each is open some hour and has something to do or to sell; not 0: []
ok   a journey of the first country keeps its towns { "places": 5, "stables": 0, "vacant": 0, "watch": 1 }; one begun today has the duties { "places": 5, "stables": 5, "vacant": 5, "watch": 8 }
kept in a home: { "general_shop": 1, "apothecary": 8 }; businesses a place: { "town": [20, 20, 20, 20, 20, 20, 20, 20, 20, 20], "village": [11, 9, 11, 9, 11, 9, 11, 9, 11, 9] }
SUMMARY 1 FAILED
```

test_town_duties.without_the_switch_19b49d40fc
```
ok   20 villages and towns of 10 peoples
ok   each has all its duties; lacking 0: []
ok   a smithy, a watch and a stable are built in each; not in 0: []
ok   each door is by a street; not 0: []
ok   each is open some hour and has something to do or to sell; not 0: []
ok   a journey of the first country keeps its towns { "places": 3, "stables": 0, "vacant": 0, "watch": 0 }; one begun today has the duties { "places": 3, "stables": 3, "vacant": 3, "watch": 3 }
kept in a home: { "general_shop": 1, "apothecary": 10 }; businesses a place: { "town": [20, 20, 20, 20, 20, 20, 20, 20, 20, 20], "village": [11, 11, 11, 11, 11, 11, 11, 11, 11, 11] }
SUMMARY PASS
```

6 pass, 1 not; SCRIPT ERROR lines 0; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_hamlets_whole | PASS | 383 | 3.7 | 1 |
| test_house_trades | PASS | 138 | 3.7 | 1 |
| test_quarters | PASS | 296 | 3.7 | 1 |
| test_seats | PASS | 253 | 3.6 | 1 |
| test_settlement_people | PASS | 155 | 3.6 | 2 |
| test_town_duties | **red** | 281 | 3.7 | 2 |
| test_town_duties.without_the_switch_19b49d40fc | PASS | 129 | 3.6 | 2 |

test_town_duties:
```
FAIL each has all its duties; lacking 5: ["fjordfolk village of seed 1: stable", "clanfolk village of seed 1: stable", "wellfolk village of seed 1: stable", "canopy_kin village of seed 1: stable", "forgefolk village of seed 1: stable"]
SUMMARY 1 FAILED
```
