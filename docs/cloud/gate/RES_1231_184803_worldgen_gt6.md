# Result 1231_184803_worldgen_gt6 (FINAL, complete, by GT6)
- branch: claude/prod-worldgen-five-try14-p4 @ 6ab138cb; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **1 pass, 2 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

taken by GT6: test_house_trades; test_towns_whole for dark_age (1 to 4); test_towns_whole for shattered_provinces (1 to 4), 18:51 UTC. **All else is free**: the plan dump, zz_dbg7, zz_dbg6, every_script_loads, the other three presets and the four last suites.

**test_house_trades: all green** (3 of 152 homes with nobody at the trade, 29 of 158 on b7847016; nothing too often).

**test_towns_whole, dark_age:1 to 4, against b7847016 (try13):**
- Cured: P5 bites (the bed moved away is named), TW8 (Zanodor's wall no longer runs through its landing).
- **New: TW1, two gaps of 7.6 m in the wall of dark_age:3 hamlet_4 at (61, -1769) and (66, -1762).** hamlet_4 is Zanodor itself (its 6 faults are these four and the two holes), the town whose wall ran through the landing on try13: probably the price of that cure (the cause was not looked into). It has 195 houses now, 238 on try13. Its stalls are named twice now.
- As before: TW1 stalls in no row (dark_age:2 hamlet_5, 3 stalls for 6; dark_age:3 hamlet_4), TW5 the straight way to the gate at Elorthas (2.1 m aside, 90 m long).
- TW10 (no hole in a yard) did not exist on try13: 4 holes of 0.25 m, two in Wilowyn's inns, two in Zanodor's garrison.

**test_towns_whole, shattered_provinces:1 to 4: one row red** (8 towns and cities). TW1: shattered_provinces:3 Zanodor (hamlet_5, the only town there with faults): the gate at (681, 2854) has no road or street through it, the nearest road is 23.3 m off its middle. This part did not run on try13.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_house_trades | 6ab138cb | pass | 165 | 3.4 | 0 |
| test_towns_whole -- only=dark_age:1,dark_age:2,dark_age:3,dark_age:4 | 6ab138cb | **FAIL** rc=1 | 530 | 3.6 | 0 |
| test_towns_whole -- only=shattered_provinces:1,shattered_provinces:2,shattered_provinces:3,shattered_provinces:4 | 6ab138cb | **FAIL** rc=1 | 504 | 3.5 | 0 |

test_house_trades @ 6ab138cb, lines asked for:
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org
PASS HT7 70 trades, each with its room  [[]]
PASS HT1 old_empire:1: 152 homes have a trade of their quarter
PASS HT2 old_empire:1: 0 of them have one next door that does the same
PASS HT3 old_empire:1: Fenothas has 25 trades in 64 homes  [[]]
PASS HT4 old_empire:1: none too often  [[]]
PASS HT5 old_empire:1: a keeper in every house, 3 of 152 with nobody at its trade  [[]]
     Fenothas { "scribe": 3, "spice_seller": 2, "cloth_seller": 2, "farrier": 1, "ploughman": 3, "carter": 6, "spinner": 4, "clock_mender": 2, "scales_keeper": 3, "wood_carver": 7, "rope_maker": 3, "book_binder": 1, "shepherd": 8, "thatcher": 3, "dairy": 2, "herb_woman": 2, "lamp_maker": 2, "net_maker": 2, "boatman": 2, "saddler": 1, "stitcher": 1, "wheelwright": 1, "healer": 1, "cook": 1, "fish_smoker": 1 }
PASS HT6 old_empire:1: twice the same
PASS P1 planted: a town of seamstresses is seen
PASS HT6 a country of number 3 has none
test_house_trades: PASS
```

**test_towns_whole -- only=dark_age:1,dark_age:2,dark_age:3,dark_age:4** @ 6ab138cb (rc=1, 530 s)
```
FAIL TW1 nothing askew, open or loose: 6 faults  [dark_age:2 hamlet_5 square: the stalls stand in no row; dark_age:2 hamlet_5 square: 3 stalls, 6 are the least for a town; dark_age:3 hamlet_4 square: the stalls stand in no row; dark_age:3 hamlet_4 square: the stalls stand in no row; dark_age:3 wall hamlet_4: a gap of 7.6 m at (61, -1769); dark_age:3 wall hamlet_4: a gap of 7.6 m at (66, -1762)]
FAIL TW5 nobody looks out of the town from the market: 1 faults  [dark_age:2 Elorthas: the way to the gate at (-760.4, -1559.8) is straight (2.1 m aside at most, 90 m long)]
FAIL TW10 no hole in a yard: 4 faults  [dark_age:1 Wilowyn: a hole 0.25 m deep in inns at (-435.4, -2889.0); dark_age:1 Wilowyn: a hole 0.25 m deep in inns at (-436.1, -2883.7); dark_age:3 Zanodor: a hole 0.25 m deep in garrison at (-129.5, -1868.7); dark_age:3 Zanodor: a hole 0.25 m deep in garrison at (-128.7, -1867.2)]
test_towns_whole: FAIL (3)
```

test_towns_whole -- only=dark_age:1,dark_age:2,dark_age:3,dark_age:4 @ 6ab138cb, lines asked for:
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org
     dark_age:1 town Ashilwyn: mill, 61 houses, 5 quarters, 0 gates, 0 faults
     dark_age:1 city Wilowyn: harbour, 163 houses, 12 quarters, 5 gates, 2 faults
     dark_age:2 town Elorthas: shrine, 69 houses, 6 quarters, 3 gates, 1 faults
     dark_age:2 town Halilmere: ford, 72 houses, 6 quarters, 3 gates, 2 faults
     dark_age:3 city Zanodor: harbour, 195 houses, 15 quarters, 5 gates, 6 faults
     dark_age:3 town Yrestead: mill, 58 houses, 5 quarters, 2 gates, 0 faults
     dark_age:4 town Wilaethas: mill, 68 houses, 6 quarters, 2 gates, 0 faults
     dark_age:4 city Eliador: ford, 113 houses, 10 quarters, 2 gates, 0 faults
PASS TW0 8 towns and cities in 4 journeys
FAIL TW1 nothing askew, open or loose: 6 faults  [dark_age:2 hamlet_5 square: the stalls stand in no row; dark_age:2 hamlet_5 square: 3 stalls, 6 are the least for a town; dark_age:3 hamlet_4 square: the stalls stand in no row; dark_age:3 hamlet_4 square: the stalls stand in no row; dark_age:3 wall hamlet_4: a gap of 7.6 m at (61, -1769); dark_age:3 wall hamlet_4: a gap of 7.6 m at (66, -1762)]
PASS TW2 no twin gates: 0 faults
PASS TW3 the wall ends at the water in a tower: 0 faults
PASS TW4 no quarter of a handful: 0 faults
FAIL TW5 nobody looks out of the town from the market: 1 faults  [dark_age:2 Elorthas: the way to the gate at (-760.4, -1559.8) is straight (2.1 m aside at most, 90 m long)]
PASS TW6 no suburb in a row: 0 faults
PASS TW8 yards whole, quays with crane and jetty: 0 faults
PASS TW9 somebody makes whatever stands there: 0 faults
FAIL TW10 no hole in a yard: 4 faults  [dark_age:1 Wilowyn: a hole 0.25 m deep in inns at (-435.4, -2889.0); dark_age:1 Wilowyn: a hole 0.25 m deep in inns at (-436.1, -2883.7); dark_age:3 Zanodor: a hole 0.25 m deep in garrison at (-129.5, -1868.7); dark_age:3 Zanodor: a hole 0.25 m deep in garrison at (-128.7, -1867.2)]
PASS TW11 no scraps of the old wall: 0 faults
PASS TW7 of the clans' homes 178 of 260 inside are tall, 0 of 21 outside
PASS P1 planted: a second gate beside the first is named
PASS P2 planted: a gate turned off its road is named
PASS P3 planted: a wall's end without its tower is named
PASS P5 planted: a bed forty metres from its house is named
PASS P6 planted: a wall over the market is named
ERROR: VoxelCraft.build_prop: nobody makes a 'harbour_crane', a camp fire stands in its place
   at: push_error (core/variant/variant_utility.cpp:1024)
   GDScript backtrace (most recent call first):
       [0] build_prop (res://world/grammar/voxel_craft.gd:974)
       [1] unmade (res://world/settlement/tests/test_towns_whole.gd:147)
       [2] _planted (res://world/settlement/tests/test_towns_whole.gd:299)
       [3] _run (res://world/settlement/tests/test_towns_whole.gd:254)
PASS P7 planted: a crane asked for as a prop is named
PASS P9 planted: a scrap of an old wall is named
PASS P8 planted: a hole in a yard is named
PASS P4 planted: a way like a ruler is named
test_towns_whole: FAIL (3)
```

**test_towns_whole -- only=shattered_provinces:1,shattered_provinces:2,shattered_provinces:3,shattered_provinces:4** @ 6ab138cb (rc=1, 504 s)
```
FAIL TW1 nothing askew, open or loose: 2 faults  [shattered_provinces:3 gate hamlet_5: no road through its middle (23.3 m off); shattered_provinces:3 way hamlet_5: no road or street through the gate at (681, 2854)]
test_towns_whole: FAIL (1)
```

test_towns_whole -- only=shattered_provinces:1,shattered_provinces:2,shattered_provinces:3,shattered_provinces:4 @ 6ab138cb, lines asked for:
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org
     shattered_provinces:1 city Zanuven: spring, 119 houses, 11 quarters, 2 gates, 0 faults
     shattered_provinces:1 town Bramilholt: mill, 65 houses, 5 quarters, 2 gates, 0 faults
     shattered_provinces:2 town Torilwick: pass, 63 houses, 5 quarters, 2 gates, 0 faults
     shattered_provinces:2 town Elorthas: ford, 78 houses, 6 quarters, 3 gates, 0 faults
     shattered_provinces:3 city Norarwick: mill, 187 houses, 14 quarters, 3 gates, 0 faults
     shattered_provinces:3 town Zanodor: harbour, 68 houses, 6 quarters, 4 gates, 2 faults
     shattered_provinces:4 town Bramarmund: crossroads, 57 houses, 6 quarters, 4 gates, 0 faults
     shattered_provinces:4 city Ashebrook: harbour, 159 houses, 12 quarters, 5 gates, 0 faults
PASS TW0 8 towns and cities in 4 journeys
FAIL TW1 nothing askew, open or loose: 2 faults  [shattered_provinces:3 gate hamlet_5: no road through its middle (23.3 m off); shattered_provinces:3 way hamlet_5: no road or street through the gate at (681, 2854)]
PASS TW2 no twin gates: 0 faults
PASS TW3 the wall ends at the water in a tower: 0 faults
PASS TW4 no quarter of a handful: 0 faults
PASS TW5 nobody looks out of the town from the market: 0 faults
PASS TW6 no suburb in a row: 0 faults
PASS TW8 yards whole, quays with crane and jetty: 0 faults
PASS TW9 somebody makes whatever stands there: 0 faults
PASS TW10 no hole in a yard: 0 faults
PASS TW11 no scraps of the old wall: 0 faults
PASS TW7 of the clans' homes 107 of 165 inside are tall, 0 of 10 outside
PASS P1 planted: a second gate beside the first is named
PASS P2 planted: a gate turned off its road is named
PASS P3 planted: a wall's end without its tower is named
PASS P5 planted: a bed forty metres from its house is named
PASS P6 planted: a wall over the market is named
ERROR: VoxelCraft.build_prop: nobody makes a 'harbour_crane', a camp fire stands in its place
   at: push_error (core/variant/variant_utility.cpp:1024)
   GDScript backtrace (most recent call first):
       [0] build_prop (res://world/grammar/voxel_craft.gd:974)
       [1] unmade (res://world/settlement/tests/test_towns_whole.gd:147)
       [2] _planted (res://world/settlement/tests/test_towns_whole.gd:299)
       [3] _run (res://world/settlement/tests/test_towns_whole.gd:254)
PASS P7 planted: a crane asked for as a prop is named
PASS P9 planted: a scrap of an old wall is named
PASS P8 planted: a hole in a yard is named
PASS P4 planted: a way like a ruler is named
test_towns_whole: FAIL (1)
```
