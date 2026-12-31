# Result 1231_193211_worldgen-whole-p4_gt6 (complete, by GT6)
- branch: claude/prod-worldgen-five-try16-p4 @ f1dd6030; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **0 pass, 1 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

taken by GT6: test_towns_whole for dark_age (1 to 4) and for shattered_provinces (1 to 4), 19:33 UTC, once GT3 has test_every_script_loads green. **All else that GT3 has not named is free.**

**test_towns_whole, dark_age:1 to 4 on f1dd6030, against 6ab138cb (try14):**
- **Cured: Zanodor's wall is whole** (no gap at (61, -1769) or (66, -1762)) and still clear of the landing (TW8); the stalls stand in rows in both towns; one of the two holes in Wilowyn's inns is gone.
- Still red: Halilmere has 3 stalls where 6 are the least (TW1); Elorthas' way to the gate at (-760.4, -1559.8) is straight (TW5, unchanged since try13); three holes of 0.25 m (TW10: Wilowyn's inns, two in Zanodor's garrison).
- New row, red: TW12, 0 m of the landing are paved to the water in Halilmere and in Zanodor.

Dropped 20:03 UTC, not begun: shattered_provinces; it runs on 63b031a4 instead (1231_200036_worldgen-whole2-p4).

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_towns_whole -- only=dark_age:1,dark_age:2,dark_age:3,dark_age:4 | f1dd6030 | **FAIL** rc=1 | 488 | 3.5 | 0 |

**test_towns_whole -- only=dark_age:1,dark_age:2,dark_age:3,dark_age:4** @ f1dd6030 (rc=1, 488 s)
```
FAIL TW1 nothing askew, open or loose: 1 faults  [dark_age:2 hamlet_5 square: 3 stalls, 6 are the least for a town]
FAIL TW5 nobody looks out of the town from the market: 1 faults  [dark_age:2 Elorthas: the way to the gate at (-760.4, -1559.8) is straight (2.1 m aside at most, 90 m long)]
FAIL TW10 no hole in a yard: 3 faults  [dark_age:1 Wilowyn: a hole 0.25 m deep in inns at (-435.4, -2889.0); dark_age:3 Zanodor: a hole 0.25 m deep in garrison at (-129.5, -1868.7); dark_age:3 Zanodor: a hole 0.25 m deep in garrison at (-128.7, -1867.2)]
FAIL TW12 no pool by a house, quays paved to the bank: 2 faults  [dark_age:2 Halilmere: 0 m of the landing are paved to the water; dark_age:3 Zanodor: 0 m of the landing are paved to the water]
test_towns_whole: FAIL (4)
```

test_towns_whole -- only=dark_age:1,dark_age:2,dark_age:3,dark_age:4 @ f1dd6030, lines asked for:
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org
     dark_age:1 town Ashilwyn: mill, 61 houses, 5 quarters, 0 gates, 0 faults
     dark_age:1 city Wilowyn: harbour, 163 houses, 12 quarters, 5 gates, 1 faults
     dark_age:2 town Elorthas: shrine, 69 houses, 6 quarters, 3 gates, 1 faults
     dark_age:2 town Halilmere: ford, 72 houses, 6 quarters, 3 gates, 2 faults
     dark_age:3 city Zanodor: harbour, 195 houses, 15 quarters, 5 gates, 3 faults
     dark_age:3 town Yrestead: mill, 58 houses, 5 quarters, 2 gates, 0 faults
     dark_age:4 town Wilaethas: mill, 68 houses, 6 quarters, 2 gates, 0 faults
     dark_age:4 city Eliador: ford, 113 houses, 10 quarters, 2 gates, 0 faults
PASS TW0 8 towns and cities in 4 journeys
FAIL TW1 nothing askew, open or loose: 1 faults  [dark_age:2 hamlet_5 square: 3 stalls, 6 are the least for a town]
PASS TW2 no twin gates: 0 faults
PASS TW3 the wall ends at the water in a tower: 0 faults
PASS TW4 no quarter of a handful: 0 faults
FAIL TW5 nobody looks out of the town from the market: 1 faults  [dark_age:2 Elorthas: the way to the gate at (-760.4, -1559.8) is straight (2.1 m aside at most, 90 m long)]
PASS TW6 no suburb in a row: 0 faults
PASS TW8 yards whole, quays with crane and jetty: 0 faults
PASS TW9 somebody makes whatever stands there: 0 faults
FAIL TW10 no hole in a yard: 3 faults  [dark_age:1 Wilowyn: a hole 0.25 m deep in inns at (-435.4, -2889.0); dark_age:3 Zanodor: a hole 0.25 m deep in garrison at (-129.5, -1868.7); dark_age:3 Zanodor: a hole 0.25 m deep in garrison at (-128.7, -1867.2)]
PASS TW11 no scraps of the old wall: 0 faults
FAIL TW12 no pool by a house, quays paved to the bank: 2 faults  [dark_age:2 Halilmere: 0 m of the landing are paved to the water; dark_age:3 Zanodor: 0 m of the landing are paved to the water]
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
       [1] unmade (res://world/settlement/tests/test_towns_whole.gd:148)
       [2] _planted (res://world/settlement/tests/test_towns_whole.gd:293)
       [3] _run (res://world/settlement/tests/test_towns_whole.gd:248)
PASS P7 planted: a crane asked for as a prop is named
PASS P9 planted: a scrap of an old wall is named
     no pool within 770 m to plant a house in
PASS P8 planted: a hole in a yard is named
PASS P4 planted: a way like a ruler is named
test_towns_whole: FAIL (4)
```
