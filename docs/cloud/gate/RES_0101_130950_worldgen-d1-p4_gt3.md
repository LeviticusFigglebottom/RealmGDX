# Result 0101_130950_worldgen-d1-p4_gt3 (part, 1 to come, 13:36 UTC, by GT3)
- branch: claude/prod-worldgen-five-try54-p4 @ 958239458; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**Still GT3's, running or waiting: test_town_every_house.** Whoever takes one of these: name it in your RES file, and it leaves this list.

```

```

**GT3 has the whole of this list, on 958239458d. test_town_duties, test_house_trades, test_settlement_people GREEN; test_town_every_house runs on and throws SCRIPT ERRORS, word at 13:35 UTC:**

`Out of bounds get index '12878232' (on base: 'PackedByteArray')` at RegionBiomeLook._texel (region_biome_look.gd:683), from shore_ice (820), from valley_we_ice.gd kind_at (94), _lands (176), _physics_process (162); each is followed by `Out of bounds get index '3' (on base: 'Array')` in shore_ice:821. Hundreds of lines.

**What GT3 reads in the code (read, not proved by a run):** before, `_map_bytes` had its full length as soon as the map was begun (`resize(map_n * map_n * 4)`). Now that the kernel makes the map, it is an EMPTY array until `_strips` are joined at the end. `map_n` is set from the beginning, so the ice, which asks while the map is still being made, reads past the end. Before the change the same question was answered out of zeros, without an error.

**Every line, whole, of the runs that have ended:**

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
ok   cast of every settlement of a valley: 7.1 ms (limit 50)
PASS
SUMMARY 20/20
```

test_town_duties
```
ok   20 villages and towns of 10 peoples
ok   each has all its duties; lacking 0: []
ok   planted: a barn nobody keeps is caught (2 villages)
ok   a smithy, a watch and a stable are built in each; not in 0: []
ok   each door is by a street; not 0: []
ok   each is open some hour and has something to do or to sell; not 0: []
ok   a journey of the first country keeps its towns { "places": 5, "stables": 0, "vacant": 0, "watch": 1 }; one begun today has the duties { "places": 5, "stables": 5, "vacant": 5, "watch": 8 }
kept in a home: { "general_shop": 1, "apothecary": 8 }; businesses a place: { "town": [20, 20, 20, 20, 20, 20, 20, 20, 20, 20], "village": [11, 10, 11, 10, 11, 10, 11, 10, 11, 10] }
SUMMARY PASS
```

3 pass, 0 not; SCRIPT ERROR lines 0; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_house_trades | PASS | 179 | 3.7 | 1 |
| test_settlement_people | PASS | 170 | 3.6 | 2 |
| test_town_duties | PASS | 292 | 3.7 | 2 |
