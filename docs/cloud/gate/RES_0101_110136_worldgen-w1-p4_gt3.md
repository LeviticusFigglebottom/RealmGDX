# Result 0101_110136_worldgen-w1-p4_gt3 (FINAL, 11:16 UTC, by GT3)
- branch: claude/prod-worldgen-five-try43-p4 @ 754557bfd; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

```

```

**GT3 has the whole of this list, on 754557bfd3.** The whole output of each suite stands below.

**Every line, whole, of the runs that have ended:**

test_every_script_loads
```
PASS ES0 3764 scripts load  []
PASS ES0b no script on the known list loads by now (take it off)  []
PASS ES1 planted: a script that calls what is not there is caught
```

test_towns_whole_only_free_cities_1_free_cities_2_free_cities_3_free_cities_4
```
     free_cities:1 city Wilowyn: harbour, 256 houses, 13 quarters, 8 gates, 0 faults
     free_cities:1 town Fenunmere: shrine, 89 houses, 7 quarters, 0 gates, 0 faults
     free_cities:2 city Halilmere: shrine, 276 houses, 14 quarters, 5 gates, 0 faults
     free_cities:2 town Caelenmere: mine, 88 houses, 6 quarters, 3 gates, 0 faults
     free_cities:3 town Varunmar: mine, 92 houses, 7 quarters, 0 gates, 0 faults
     free_cities:3 city Fenedor: mill, 246 houses, 15 quarters, 4 gates, 0 faults
     free_cities:4 town Ashebrook: -, 81 houses, 6 quarters, 0 gates, 0 faults
     free_cities:4 town Drailbrook: mine, 78 houses, 7 quarters, 3 gates, 0 faults
     free_cities:4 metropolis Pellaven: ford, 273 houses, 15 quarters, 5 gates, 0 faults
PASS TW0 9 towns and cities in 4 journeys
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
PASS TW7 of the clans' homes 105 of 165 inside are tall, 0 of 4 outside
PASS P1 planted: a second gate beside the first is named
PASS P2 planted: a gate turned off its road is named
PASS P3 planted: a wall's end without its tower is named
     NOT SEEN: this town has no bed, none is planted
PASS P6 planted: a wall over the market is named
ERROR: VoxelCraft.build_prop: nobody makes a 'harbour_crane', a camp fire stands in its place
   GDScript backtrace (most recent call first):
       [0] build_prop (res://world/grammar/voxel_craft.gd:974)
       [1] unmade (res://world/settlement/tests/test_towns_whole.gd:155)
       [2] _planted (res://world/settlement/tests/test_towns_whole.gd:483)
       [3] _run (res://world/settlement/tests/test_towns_whole.gd:438)
PASS P7 planted: a crane asked for as a prop is named
PASS P9 planted: a scrap of an old wall is named
     no pool within 770 m to plant a house in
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
test_towns_whole: PASS
```

2 pass, 0 not; SCRIPT ERROR lines 0; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_every_script_loads | PASS | 162 | 3.0 | 2 |
| test_towns_whole_only_free_cities_1_free_cities_2_free_cities_3_free_cities_4 | PASS | 577 | 3.4 | 1 |
