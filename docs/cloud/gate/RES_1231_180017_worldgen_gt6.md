# Result 1231_180017_worldgen_gt6 (complete, by GT6)
- branch: claude/prod-worldgen-five-try13 @ b7847016; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **0 pass, 2 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

taken by GT6: test_house_trades; test_towns_whole only=dark_age:1..4; test_towns_whole only=shattered_provinces:1..4, 18:03 UTC. **All else is free**, the other three town parts and every_script_loads too.

**test_house_trades: HT4 and HT5 red, the rest green** (old_empire:1, whole output below; the suite is new, there is no older run to compare).
- **HT4**: the wood carver is too frequent in five towns, in Fenothas the scribe as well. There: 11 wood carvers where the test lets 8 be (`most` 10, 69 homes), 7 scribes where it lets 6 be (`most` 14). The wood carver stands in the list `any`, so every quarter can draw it; that may be why it is the same trade in all five (read in the table, not tried).
- **HT5**: every lived-in house has its keeper (the list of empty ones is empty). Red is the second half of the row: in 29 of 158 homes (18 %) nobody works at the house's own trade, 10 % is allowed.

**test_towns_whole, dark_age:1 to 4: four rows red** (8 towns and cities; whole output below, 476 s, no SCRIPT ERROR; the camp-fire ERROR lines belong to plant P7).
- **P5, a plant that does not bite here: look at this one first.** A garden bed is moved 40 m away from its house and `SettlementAudit.faults` counts no more than before. So on this ground the audit's word about beds proves nothing. The row compares only the number of faults; whether the moved bed was not seen, or another fault went away as it came, I have not tried.
- TW1: market stalls in no row (dark_age:2 hamlet_5, dark_age:3 hamlet_4); hamlet_5 has 3 stalls, 6 are the least.
- TW5: dark_age:2 Elorthas, the way to the gate at (-760.4, -1559.8) is straight, 2.1 m aside at most over 90 m (5 m are asked).
- TW8: dark_age:3 Zanodor, its wall runs through the landing.

Dropped 18:50 UTC, not begun: test_towns_whole for shattered_provinces; it runs on 6ab138cb instead (1231_184803_worldgen).

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_house_trades | b7847016 | **FAIL** rc=1 | 146 | 3.4 | 0 |
| test_towns_whole -- only=dark_age:1,dark_age:2,dark_age:3,dark_age:4 | b7847016 | **FAIL** rc=1 | 476 | 3.6 | 0 |

**test_house_trades** @ b7847016 (rc=1, 146 s)
```
FAIL HT4 old_empire:1: none too often  [["Draunbrook wood_carver", "Ithenholt wood_carver", "Fenothas scribe", "Fenothas wood_carver", "Rosiador wood_carver", "Varuford wood_carver"]]
FAIL HT5 old_empire:1: a keeper in every house, 29 of 158 with nobody at its trade  [[]]
test_house_trades: FAIL (2)
```

test_house_trades @ b7847016, lines asked for:
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org
PASS HT7 70 trades, each with its room  [[]]
PASS HT1 old_empire:1: 158 homes have a trade of their quarter
PASS HT2 old_empire:1: 0 of them have one next door that does the same
PASS HT3 old_empire:1: Fenothas has 24 trades in 69 homes  [[]]
FAIL HT4 old_empire:1: none too often  [["Draunbrook wood_carver", "Ithenholt wood_carver", "Fenothas scribe", "Fenothas wood_carver", "Rosiador wood_carver", "Varuford wood_carver"]]
FAIL HT5 old_empire:1: a keeper in every house, 29 of 158 with nobody at its trade  [[]]
     Fenothas { "scribe": 7, "spice_seller": 4, "cloth_seller": 2, "scales_keeper": 4, "saddler": 2, "wood_carver": 11, "clock_mender": 1, "spinner": 4, "rope_maker": 2, "carter": 7, "book_binder": 1, "shepherd": 7, "healer": 3, "ploughman": 2, "rug_weaver": 1, "herb_woman": 1, "joiner": 1, "lamp_maker": 1, "painter": 2, "widow_of_means": 1, "farrier": 2, "cook": 1, "boatman": 1, "stitcher": 1 }
PASS HT6 old_empire:1: twice the same
PASS P1 planted: a town of seamstresses is seen
PASS HT6 a country of number 3 has none
test_house_trades: FAIL (2)
```

**test_towns_whole -- only=dark_age:1,dark_age:2,dark_age:3,dark_age:4** @ b7847016 (rc=1, 476 s)
```
FAIL TW1 nothing askew, open or loose: 3 faults  [dark_age:2 hamlet_5 square: the stalls stand in no row; dark_age:2 hamlet_5 square: 3 stalls, 6 are the least for a town; dark_age:3 hamlet_4 square: the stalls stand in no row]
FAIL TW5 nobody looks out of the town from the market: 1 faults  [dark_age:2 Elorthas: the way to the gate at (-760.4, -1559.8) is straight (2.1 m aside at most, 90 m long)]
FAIL TW8 yards whole, quays with crane and jetty: 1 faults  [dark_age:3 Zanodor: its wall runs through landing]
FAIL P5 planted: a bed forty metres from its house is named
test_towns_whole: FAIL (4)
```

test_towns_whole -- only=dark_age:1,dark_age:2,dark_age:3,dark_age:4 @ b7847016, lines asked for:
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org
     dark_age:1 town Ashilwyn: mill, 71 houses, 5 quarters, 0 gates, 0 faults
     dark_age:1 city Wilowyn: harbour, 163 houses, 12 quarters, 5 gates, 0 faults
     dark_age:2 town Elorthas: shrine, 69 houses, 6 quarters, 3 gates, 1 faults
     dark_age:2 town Halilmere: ford, 72 houses, 6 quarters, 3 gates, 2 faults
     dark_age:3 city Zanodor: harbour, 238 houses, 15 quarters, 4 gates, 2 faults
     dark_age:3 town Yrestead: mill, 59 houses, 5 quarters, 2 gates, 0 faults
     dark_age:4 town Wilaethas: mill, 71 houses, 6 quarters, 2 gates, 0 faults
     dark_age:4 city Eliador: ford, 112 houses, 9 quarters, 2 gates, 0 faults
PASS TW0 8 towns and cities in 4 journeys
FAIL TW1 nothing askew, open or loose: 3 faults  [dark_age:2 hamlet_5 square: the stalls stand in no row; dark_age:2 hamlet_5 square: 3 stalls, 6 are the least for a town; dark_age:3 hamlet_4 square: the stalls stand in no row]
PASS TW2 no twin gates: 0 faults
PASS TW3 the wall ends at the water in a tower: 0 faults
PASS TW4 no quarter of a handful: 0 faults
FAIL TW5 nobody looks out of the town from the market: 1 faults  [dark_age:2 Elorthas: the way to the gate at (-760.4, -1559.8) is straight (2.1 m aside at most, 90 m long)]
PASS TW6 no suburb in a row: 0 faults
FAIL TW8 yards whole, quays with crane and jetty: 1 faults  [dark_age:3 Zanodor: its wall runs through landing]
PASS TW9 somebody makes whatever stands there: 0 faults
PASS TW7 of the clans' homes 228 of 306 inside are tall, 0 of 21 outside
PASS P1 planted: a second gate beside the first is named
PASS P2 planted: a gate turned off its road is named
PASS P3 planted: a wall's end without its tower is named
FAIL P5 planted: a bed forty metres from its house is named
PASS P6 planted: a wall over the market is named
ERROR: VoxelCraft.build_prop: nobody makes a 'harbour_crane', a camp fire stands in its place
   at: push_error (core/variant/variant_utility.cpp:1024)
   GDScript backtrace (most recent call first):
       [0] build_prop (res://world/grammar/voxel_craft.gd:974)
       [1] unmade (res://world/settlement/tests/test_towns_whole.gd:145)
       [2] _planted (res://world/settlement/tests/test_towns_whole.gd:254)
       [3] _run (res://world/settlement/tests/test_towns_whole.gd:209)
PASS P7 planted: a crane asked for as a prop is named
PASS P4 planted: a way like a ruler is named
test_towns_whole: FAIL (4)
```
