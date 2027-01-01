# Result 0101_121419_worldgen-e1-p4_gt4 (FINAL)
- branch: claude/prod-worldgen-five-try49-p4; run on fdab99e1; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 31 Dec)
- 3 pass, 0 not green; SCRIPT ERROR 0

**dark_age, shattered_provinces and frontier_colonies, 1 to 4 each, on fdab99e1: all green, no fault in any town, P24 green too.** With GT8's free_cities and old_empire the twenty are whole.
FINAL

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_towns_whole dark_age 1 to 4 | only=dark_age:1,dark_age:2,dark_age:3,dark_age:4 | PASS | 452 | 3.8 | 0 | - | fdab99e1 |
| test_towns_whole frontier_colonies 1 to 4 | only=frontier_colonies:1,frontier_colonies:2,frontier_colonies:3,frontier_colonies:4 | PASS | 403 | 3.7 | 0 | - | fdab99e1 |
| test_towns_whole shattered_provinces 1 to 4 | only=shattered_provinces:1,shattered_provinces:2,shattered_provinces:3,shattered_provinces:4 | PASS | 449 | 3.8 | 0 | - | fdab99e1 |

test_towns_whole dark_age 1 to 4, the lines asked for:
```
     dark_age:1 town Ashilwyn: mill, 71 houses, 4 quarters, 0 gates, 0 faults
     dark_age:1 city Wilowyn: harbour, 171 houses, 12 quarters, 4 gates, 0 faults
       its wall met { "cut_road": 2, "wall_wet": 4, "wall_road": 1 }
     dark_age:2 town Elorthas: shrine, 67 houses, 6 quarters, 3 gates, 0 faults
     dark_age:2 town Halilmere: ford, 64 houses, 5 quarters, 3 gates, 0 faults
       its wall met { "wall_wet": 2 }
     dark_age:3 city Zanodor: harbour, 197 houses, 15 quarters, 5 gates, 0 faults
       its wall met { "cut_road": 3, "wall_road": 1 }
     dark_age:3 town Yrestead: mill, 67 houses, 5 quarters, 2 gates, 0 faults
     dark_age:4 town Wilaethas: mill, 68 houses, 6 quarters, 2 gates, 0 faults
     dark_age:4 city Eliador: ford, 145 houses, 11 quarters, 2 gates, 0 faults
       its wall met { "wall_wet": 4 }
PASS TW1 nothing askew, open or loose: 0 faults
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
PASS TW13 one gate before a fork: 0 faults
PASS TW14 a town's ground is told as drained: 0 faults
PASS TW15 the gardens are dug in beds: 0 faults
PASS TW16 a quay slopes to its bank without a stair: 0 faults
PASS TW17 a castle stands over its town, and a horse walks up to it: 0 faults
PASS TW18 who comes by the road sees the town over the grass: 0 faults
PASS TW19 the old wall has no hole but where a street goes through: 0 faults
PASS TW20 the watch has its yard: 0 faults
PASS TW21 no two places of one name with the hand-written ones: 0 faults
```

test_towns_whole frontier_colonies 1 to 4, the lines asked for:
```
     frontier_colonies:1 town Fenothas: ford, 58 houses, 4 quarters, 3 gates, 0 faults
       its wall met { "wall_wet": 1 }
     frontier_colonies:1 town Ashilwyn: harbour, 58 houses, 5 quarters, 0 gates, 0 faults
     frontier_colonies:2 town Halilmere: pass, 57 houses, 5 quarters, 3 gates, 0 faults
     frontier_colonies:2 town Elorthas: harbour, 61 houses, 5 quarters, 3 gates, 0 faults
       its wall met { "wall_wet": 3 }
     frontier_colonies:3 town Moraedor: crossroads, 53 houses, 4 quarters, 4 gates, 0 faults
     frontier_colonies:3 town Aliwick: harbour, 55 houses, 5 quarters, 3 gates, 0 faults
       its wall met { "wall_wet": 2 }
     frontier_colonies:4 town Ashebrook: harbour, 58 houses, 5 quarters, 3 gates, 0 faults
       its wall met { "wall_wet": 3 }
     frontier_colonies:4 town Belenwick: ford, 60 houses, 5 quarters, 0 gates, 0 faults
PASS TW1 nothing askew, open or loose: 0 faults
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
PASS TW13 one gate before a fork: 0 faults
PASS TW14 a town's ground is told as drained: 0 faults
PASS TW15 the gardens are dug in beds: 0 faults
PASS TW16 a quay slopes to its bank without a stair: 0 faults
PASS TW17 a castle stands over its town, and a horse walks up to it: 0 faults
PASS TW18 who comes by the road sees the town over the grass: 0 faults
PASS TW19 the old wall has no hole but where a street goes through: 0 faults
PASS TW20 the watch has its yard: 0 faults
PASS TW21 no two places of one name with the hand-written ones: 0 faults
```

test_towns_whole shattered_provinces 1 to 4, the lines asked for:
```
     shattered_provinces:1 city Zanuven: spring, 131 houses, 11 quarters, 2 gates, 0 faults
     shattered_provinces:1 town Bramilholt: mill, 67 houses, 6 quarters, 2 gates, 0 faults
     shattered_provinces:2 town Torilwick: pass, 63 houses, 5 quarters, 2 gates, 0 faults
     shattered_provinces:2 town Elorthas: ford, 76 houses, 6 quarters, 3 gates, 0 faults
     shattered_provinces:3 city Norarwick: mill, 173 houses, 13 quarters, 3 gates, 0 faults
     shattered_provinces:3 town Zanodor: harbour, 70 houses, 5 quarters, 2 gates, 0 faults
       its wall met { "wall_wet": 1 }
     shattered_provinces:4 town Bramarmund: crossroads, 60 houses, 6 quarters, 3 gates, 0 faults
     shattered_provinces:4 city Ashebrook: harbour, 163 houses, 13 quarters, 4 gates, 0 faults
       its wall met { "cut_road": 2, "wall_road": 1 }
PASS TW1 nothing askew, open or loose: 0 faults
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
PASS TW13 one gate before a fork: 0 faults
PASS TW14 a town's ground is told as drained: 0 faults
PASS TW15 the gardens are dug in beds: 0 faults
PASS TW16 a quay slopes to its bank without a stair: 0 faults
PASS TW17 a castle stands over its town, and a horse walks up to it: 0 faults
PASS TW18 who comes by the road sees the town over the grass: 0 faults
PASS TW19 the old wall has no hole but where a street goes through: 0 faults
PASS TW20 the watch has its yard: 0 faults
PASS TW21 no two places of one name with the hand-written ones: 0 faults
```
