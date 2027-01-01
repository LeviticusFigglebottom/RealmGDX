# Result 0101_121419_worldgen-e1-p4_gt8 (FINAL, 12:38 UTC, by GT8)
- branch: claude/prod-worldgen-five-try49-p4@fdab99e1; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | verdict | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|---|
| test_every_script_loads | PASS | 0 | 162 | 0 | 0 |
| test_towns_whole_dark_age | PASS | 0 | 617 | 0 | 0 |
| test_towns_whole_free_cities | PASS | 0 | 440 | 0 | 0 |
| test_towns_whole_frontier_colonies | PASS | 0 | 504 | 0 | 0 |
| test_towns_whole_old_empire | PASS | 0 | 482 | 0 | 0 |
| test_towns_whole_shattered_provinces | PASS | 0 | 531 | 0 | 0 |

**test_every_script_loads** (rc=0, 162 s)
```
```

**test_towns_whole_dark_age** (rc=0, 617 s)
```
```

**test_towns_whole_free_cities** (rc=0, 440 s)
```
```

**test_towns_whole_frontier_colonies** (rc=0, 504 s)
```
```

**test_towns_whole_old_empire** (rc=0, 482 s)
```
```

**test_towns_whole_shattered_provinces** (rc=0, 531 s)
```
```

**Taken by GT8, 12:16 and 12:28 UTC: test_every_script_loads and test_towns_whole of all five worlds, 1 to 4 each (free_cities, old_empire, frontier_colonies, dark_age, shattered_provinces).**

**test_towns_whole free_cities 1 to 4 on fdab99e1: the lines asked for, whole**
```
     free_cities:1 city Wilowyn: harbour, 256 houses, 13 quarters, 8 gates, 0 faults
       its wall met { "cut_road": 1, "wall_wet": 3 }
     free_cities:1 town Fenunmere: shrine, 89 houses, 7 quarters, 0 gates, 0 faults
     free_cities:2 city Halilmere: shrine, 276 houses, 14 quarters, 5 gates, 0 faults
     free_cities:2 town Caelenmere: mine, 88 houses, 6 quarters, 3 gates, 0 faults
     free_cities:3 town Varunmar: mine, 92 houses, 7 quarters, 0 gates, 0 faults
     free_cities:3 city Fenedor: mill, 246 houses, 15 quarters, 4 gates, 0 faults
     free_cities:4 town Ashebrook: -, 81 houses, 6 quarters, 0 gates, 0 faults
     free_cities:4 town Drailbrook: mine, 78 houses, 7 quarters, 3 gates, 0 faults
     free_cities:4 metropolis Pellaven: ford, 273 houses, 15 quarters, 5 gates, 0 faults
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

**test_towns_whole old_empire 1 to 4 on fdab99e1: the lines asked for, whole**
```
     old_empire:1 city Fenothas: ford, 132 houses, 10 quarters, 2 gates, 0 faults
       its wall met { "wall_wet": 3 }
     old_empire:1 town Rosiador: mine, 61 houses, 6 quarters, 0 gates, 0 faults
     old_empire:2 town Eviric: mill, 81 houses, 6 quarters, 3 gates, 0 faults
     old_empire:2 city Pelluric: ford, 118 houses, 11 quarters, 4 gates, 0 faults
       its wall met { "wall_wet": 1 }
     old_empire:3 town Ulobrook: mill, 59 houses, 5 quarters, 0 gates, 0 faults
     old_empire:3 city Ulormund: shrine, 192 houses, 14 quarters, 4 gates, 0 faults
     old_empire:4 town Caelawyn: mine, 58 houses, 5 quarters, 3 gates, 0 faults
     old_empire:4 city Ashebrook: harbour, 130 houses, 11 quarters, 4 gates, 0 faults
       its wall met { "wall_wet": 1 }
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

