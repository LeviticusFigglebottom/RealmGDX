# Result 0101_114036_worldgen-a1-p4_gt3 (FINAL, 11:55 UTC, by GT3)
- branch: claude/prod-worldgen-five-try45-p4 @ 5660902cb; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

```

```

**GT3 has the whole of this list.** The whole output of each run stands below as it ends.
**census: zz_census.gd does not load on 5660902cb9**: `Parse Error: There is already a variable named "places" declared in this scope`, zz_census.gd:23, so neither count ran and test_every_script_loads is red in ES0 by the same file (4412 scripts load besides).

**Every line, whole, of the runs that have ended:**

test_every_script_loads
```
SCRIPT ERROR: Parse Error: There is already a variable named "places" declared in this scope.
          GDScript backtrace (most recent call first):
              [0] _initialize (res://tests/test_every_script_loads.gd:34)
ERROR: Failed to load script "res://world/settlement/tools/zz_census.gd" with error "Parse error".
   GDScript backtrace (most recent call first):
       [0] _initialize (res://tests/test_every_script_loads.gd:34)
FAIL ES0 4412 scripts load  [res://world/settlement/tools/zz_census.gd]
PASS ES0b no script on the known list loads by now (take it off)  []
PASS ES1 planted: a script that calls what is not there is caught
```

test_towns_whole_only_dark_age_3_shattered_provinces_4_dark_age_1_free_cities_1
```
     dark_age:3 city Zanodor: harbour, 197 houses, 15 quarters, 5 gates, 2 faults
       its wall met { "cut_road": 2, "wall_road": 1 }
     dark_age:3 town Yrestead: mill, 67 houses, 5 quarters, 2 gates, 0 faults
     shattered_provinces:4 town Bramarmund: crossroads, 60 houses, 6 quarters, 3 gates, 0 faults
     shattered_provinces:4 city Ashebrook: harbour, 163 houses, 13 quarters, 4 gates, 2 faults
       its wall met { "cut_road": 2, "wall_road": 1 }
     dark_age:1 town Ashilwyn: mill, 71 houses, 4 quarters, 0 gates, 0 faults
     dark_age:1 city Wilowyn: harbour, 171 houses, 12 quarters, 4 gates, 0 faults
       its wall met { "wall_wet": 4, "wall_road": 1 }
     free_cities:1 city Wilowyn: harbour, 256 houses, 13 quarters, 8 gates, 0 faults
       its wall met { "cut_road": 1, "wall_wet": 3 }
     free_cities:1 town Fenunmere: shrine, 89 houses, 7 quarters, 0 gates, 0 faults
PASS TW0 8 towns and cities in 4 journeys
FAIL TW1 nothing askew, open or loose: 4 faults  [dark_age:3 wall hamlet_4: a gap of 14.9 m at (69, -1652); dark_age:3 wall hamlet_4: a gap of 14.9 m at (56, -1645); shattered_provinces:4 wall hamlet_5: a gap of 10.3 m at (-312, -2627); shattered_provinces:4 wall hamlet_5: a gap of 14.7 m at (-318, -2614)]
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
PASS TW7 of the clans' homes 116 of 173 inside are tall, 0 of 11 outside
PASS P1 planted: a second gate beside the first is named
PASS P2 planted: a gate turned off its road is named
PASS P20 a road through a piece of the wall takes its own width of it, not the piece  [[(0.0, 6.0), (9.5, 15.5)]]
PASS P21 planted: a piece with something on all of it is not built
PASS P3 planted: a wall's end without its tower is named
PASS P5 planted: a bed forty metres from its house is named
PASS P6 planted: a wall over the market is named
ERROR: VoxelCraft.build_prop: nobody makes a 'harbour_crane', a camp fire stands in its place
   GDScript backtrace (most recent call first):
       [0] build_prop (res://world/grammar/voxel_craft.gd:1026)
       [1] unmade (res://world/settlement/tests/test_towns_whole.gd:155)
       [2] _planted (res://world/settlement/tests/test_towns_whole.gd:496)
       [3] _run (res://world/settlement/tests/test_towns_whole.gd:447)
PASS P7 planted: a crane asked for as a prop is named
PASS P9 planted: a scrap of an old wall is named
PASS P10 planted: a house in a pool is named
PASS P12 planted: ground of a town beyond what is drained is named
PASS P13 planted: gardens of nothing but grass are named
PASS P14 planted: a stair of quarter metres before a quay is named, a slope is not
PASS P15 planted: a castle on the town's own level is named
PASS P16 planted: high grass before a town is named, and a country shorn bare
PASS P18 planted: a city without its castle is named
PASS P17 planted: a hole in an old wall is named
PASS P11 planted: two gates before a fork are named
PASS P8 planted: a hole in a yard is named
PASS P4 planted: a way like a ruler is named
test_towns_whole: FAIL (1)
```

0 pass, 2 not; SCRIPT ERROR lines 1; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_every_script_loads | **red** | 166 | 3.6 | 2 |
| test_towns_whole_only_dark_age_3_shattered_provinces_4_dark_age_1_free_cities_1 | **red** | 511 | 3.8 | 1 |

test_every_script_loads:
```
SCRIPT ERROR: Parse Error: There is already a variable named "places" declared in this scope.
FAIL ES0 4412 scripts load  [res://world/settlement/tools/zz_census.gd]
```

test_towns_whole_only_dark_age_3_shattered_provinces_4_dark_age_1_free_cities_1:
```
FAIL TW1 nothing askew, open or loose: 4 faults  [dark_age:3 wall hamlet_4: a gap of 14.9 m at (69, -1652); dark_age:3 wall hamlet_4: a gap of 14.9 m at (56, -1645); shattered_provinces:4 wall hamlet_5: a gap of 10.3 m at (-312, -2627); shattered_provinces:4 wall hamlet_5: a gap of 14.7 m at (-318, -2614)]
test_towns_whole: FAIL (1)
```
