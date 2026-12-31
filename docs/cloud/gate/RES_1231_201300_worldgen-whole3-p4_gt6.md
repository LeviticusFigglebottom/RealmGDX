# Result 1231_201300_worldgen-whole3-p4_gt6 (FINAL, complete, by GT6)
- branch: claude/prod-worldgen-five-try19-p4 @ 25cb59c4; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **0 pass, 2 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

taken by GT6: test_towns_whole for shattered_provinces (1 to 4) and for dark_age (1 to 4), 20:15 UTC. **All else that nobody has named is free.**

**test_towns_whole, shattered_provinces:1 to 4 on 25cb59c4 (every script loads: GT3), against 6ab138cb (try14), the last time this list ran:**
- **Cured: Zanodor's gate at (681, 2854) has its road.** No fault in that town any more.
- **New, the only red: shattered_provinces:4 Ashebrook (hamlet_5), a gap of 1.4 m in the wall at (-315, -2629);** the town had no fault on try14. All other rows are green, TW10 to TW12 too.

**test_towns_whole, dark_age:1 to 4 on 25cb59c4: one red row left (four on f1dd6030).** Cured: Halilmere's stalls (TW1), all three holes in the yards (TW10), the landings paved to the water in Halilmere and Zanodor (TW12). Left: TW5, Elorthas (dark_age:2), the way to the gate at (-760.4, -1559.8), 2.1 m aside at most over 90 m; it has not moved by a hair since try13, so no cure has reached this way so far.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_towns_whole -- only=shattered_provinces:1,shattered_provinces:2,shattered_provinces:3,shattered_provinces:4 | 25cb59c4 | **FAIL** rc=1 | 421 | 3.6 | 0 |
| test_towns_whole -- only=dark_age:1,dark_age:2,dark_age:3,dark_age:4 | 25cb59c4 | **FAIL** rc=1 | 536 | 3.6 | 0 |

**test_towns_whole -- only=shattered_provinces:1,shattered_provinces:2,shattered_provinces:3,shattered_provinces:4** @ 25cb59c4 (rc=1, 421 s)
```
FAIL TW1 nothing askew, open or loose: 1 faults  [shattered_provinces:4 wall hamlet_5: a gap of 1.4 m at (-315, -2629)]
test_towns_whole: FAIL (1)
```

test_towns_whole -- only=shattered_provinces:1,shattered_provinces:2,shattered_provinces:3,shattered_provinces:4 @ 25cb59c4, lines asked for:
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org
     shattered_provinces:1 city Zanuven: spring, 119 houses, 11 quarters, 2 gates, 0 faults
     shattered_provinces:1 town Bramilholt: mill, 60 houses, 6 quarters, 2 gates, 0 faults
     shattered_provinces:2 town Torilwick: pass, 63 houses, 5 quarters, 2 gates, 0 faults
     shattered_provinces:2 town Elorthas: ford, 78 houses, 6 quarters, 3 gates, 0 faults
     shattered_provinces:3 city Norarwick: mill, 187 houses, 14 quarters, 3 gates, 0 faults
     shattered_provinces:3 town Zanodor: harbour, 68 houses, 6 quarters, 3 gates, 0 faults
     shattered_provinces:4 town Bramarmund: crossroads, 60 houses, 5 quarters, 3 gates, 0 faults
     shattered_provinces:4 city Ashebrook: harbour, 157 houses, 14 quarters, 5 gates, 1 faults
PASS TW0 8 towns and cities in 4 journeys
FAIL TW1 nothing askew, open or loose: 1 faults  [shattered_provinces:4 wall hamlet_5: a gap of 1.4 m at (-315, -2629)]
PASS TW2 no twin gates: 0 faults
PASS TW3 the wall ends at the water in a tower: 0 faults
PASS TW4 no quarter of a handful: 0 faults
PASS TW5 nobody looks out of the town from the market: 0 faults
PASS TW6 no suburb in a row: 0 faults
PASS TW8 yards whole, quays with crane and jetty: 0 faults
PASS TW9 somebody makes whatever stands there: 0 faults
PASS TW10 no hole in a yard: 0 faults
PASS TW11 no scraps of the old wall: 0 faults
PASS TW12 no pool by a house, quays paved to the bank: 0 faults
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
       [1] unmade (res://world/settlement/tests/test_towns_whole.gd:148)
       [2] _planted (res://world/settlement/tests/test_towns_whole.gd:293)
       [3] _run (res://world/settlement/tests/test_towns_whole.gd:248)
PASS P7 planted: a crane asked for as a prop is named
PASS P9 planted: a scrap of an old wall is named
PASS P10 planted: a house in a pool is named
PASS P8 planted: a hole in a yard is named
PASS P4 planted: a way like a ruler is named
test_towns_whole: FAIL (1)
```

**test_towns_whole -- only=dark_age:1,dark_age:2,dark_age:3,dark_age:4** @ 25cb59c4 (rc=1, 536 s)
```
FAIL TW5 nobody looks out of the town from the market: 1 faults  [dark_age:2 Elorthas: the way to the gate at (-760.4, -1559.8) is straight (2.1 m aside at most, 90 m long)]
test_towns_whole: FAIL (1)
```

test_towns_whole -- only=dark_age:1,dark_age:2,dark_age:3,dark_age:4 @ 25cb59c4, lines asked for:
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org
     dark_age:1 town Ashilwyn: mill, 64 houses, 5 quarters, 0 gates, 0 faults
     dark_age:1 city Wilowyn: harbour, 163 houses, 12 quarters, 5 gates, 0 faults
     dark_age:2 town Elorthas: shrine, 69 houses, 6 quarters, 3 gates, 1 faults
     dark_age:2 town Halilmere: ford, 70 houses, 6 quarters, 3 gates, 0 faults
     dark_age:3 city Zanodor: harbour, 195 houses, 15 quarters, 5 gates, 0 faults
     dark_age:3 town Yrestead: mill, 58 houses, 5 quarters, 2 gates, 0 faults
     dark_age:4 town Wilaethas: mill, 68 houses, 6 quarters, 2 gates, 0 faults
     dark_age:4 city Eliador: ford, 113 houses, 10 quarters, 2 gates, 0 faults
PASS TW0 8 towns and cities in 4 journeys
PASS TW1 nothing askew, open or loose: 0 faults
PASS TW2 no twin gates: 0 faults
PASS TW3 the wall ends at the water in a tower: 0 faults
PASS TW4 no quarter of a handful: 0 faults
FAIL TW5 nobody looks out of the town from the market: 1 faults  [dark_age:2 Elorthas: the way to the gate at (-760.4, -1559.8) is straight (2.1 m aside at most, 90 m long)]
PASS TW6 no suburb in a row: 0 faults
PASS TW8 yards whole, quays with crane and jetty: 0 faults
PASS TW9 somebody makes whatever stands there: 0 faults
PASS TW10 no hole in a yard: 0 faults
PASS TW11 no scraps of the old wall: 0 faults
PASS TW12 no pool by a house, quays paved to the bank: 0 faults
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
test_towns_whole: FAIL (1)
```
