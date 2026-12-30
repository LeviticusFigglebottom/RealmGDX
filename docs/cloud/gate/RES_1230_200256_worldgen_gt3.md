# Result 1230_200256_worldgen_gt3 (final, 20:21 UTC, by GT3)
- branch: claude/prod-worldgen-five-try12 @ 508504155; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**test_towns_whole, only=old_empire:1: ALL GREEN on 508504155c.** SCRIPT ERROR lines: 0. The whole output:

```
     old_empire:1 city Fenothas: ford, 117 houses, 10 quarters, 2 gates, 0 faults
     old_empire:1 town Rosiador: mine, 62 houses, 6 quarters, 0 gates, 0 faults
PASS TW0 2 towns and cities in 1 journeys
PASS TW1 nothing askew, open or loose: 0 faults
PASS TW2 no twin gates: 0 faults
PASS TW3 the wall ends at the water in a tower: 0 faults
PASS TW4 no quarter of a handful: 0 faults
PASS TW5 nobody looks out of the town from the market: 0 faults
PASS TW6 no suburb in a row: 0 faults
PASS TW8 yards whole, quays with crane and jetty: 0 faults
PASS TW7 of the clans' homes 57 of 97 inside are tall, 0 of 5 outside
PASS P1 planted: a second gate beside the first is named
PASS P2 planted: a gate turned off its road is named
PASS P3 planted: a wall's end without its tower is named
PASS P5 planted: a bed forty metres from its house is named
PASS P6 planted: a wall over the market is named
PASS P4 planted: a way like a ruler is named
test_towns_whole: PASS
```

**test_every_script_loads: green (3758 scripts). test_quarter_things: green, the crane too.**

**old_empire:1:5, SCRIPT ERROR lines: 0.** The archive: branch `claude/cloud-gt3-plans`, `docs/cloud/gate/files/plans_1230_200256.tar.gz`; the second round comes as plans_1230_200256b.tar.gz.

```
DUMP old_empire:1:5 settlement_hamlet_4 Fenothas city of clanfolk, 117 houses, 10 quarters, ruled by realm, river 102 m, water 999 m, walls 95, wealth 3
DUMP old_empire:1:5 settlement_hamlet_5 Rosiador town of clanfolk, 62 houses, 6 quarters, ruled by -, river 1208 m, water 921 m, walls 0, wealth 3
TIME 123121 ms
```

**The second round:** plans_1230_200256b.tar.gz, SCRIPT ERROR lines: 0:

```
DUMP free_cities:2:5 settlement_hamlet_4 Halilmere city of imperial, 265 houses, 14 quarters, ruled by realm, river 889 m, water 999 m, walls 321, wealth 3
DUMP free_cities:2:5 settlement_hamlet_5 Caelenmere town of clanfolk, 74 houses, 7 quarters, ruled by -, river 534 m, water 999 m, walls 83, wealth 3
TIME 144113 ms
DUMP free_cities:3:5 settlement_hamlet_4 Varunmar town of clanfolk, 73 houses, 6 quarters, ruled by -, river 273 m, water 999 m, walls 0, wealth 3
DUMP free_cities:3:5 settlement_hamlet_5 Fenedor city of imperial, 280 houses, 15 quarters, ruled by realm, river 226 m, water 999 m, walls 377, wealth 3
TIME 119471 ms
DUMP old_empire:3:5 settlement_hamlet_4 Ulobrook town of fjordfolk, 59 houses, 5 quarters, ruled by -, river 131 m, water 999 m, walls 0, wealth 3
DUMP old_empire:3:5 settlement_hamlet_5 Ulormund city of clanfolk, 200 houses, 14 quarters, ruled by realm, river 2781 m, water 999 m, walls 148, wealth 3
TIME 66672 ms
```

**test_settlement_placement, each settlement with a fault and its lines, uncut:**

```
       seed 1 hamlet_2 imperial city: 153 buildings, misses { "compound_castle": 1, "taken": 4183, "street": 622, "door": 22, "relief": 29, "outline": 192, "row": 170 }, 1 faults
         wall hamlet_2: a road runs into it at (-324, 64)
       seed 2 hamlet_2 fenfolk town: 79 buildings, misses { "compound_castle": 1, "compound_temple_close": 1, "street": 467, "taken": 3309, "outline": 201, "relief": 1, "door": 16, "row": 20 }, 2 faults
         hamlet_2 square: the stalls stand in no row
         hamlet_2 square: the stalls stand in no row
       seed 2 hamlet_2 canopy_kin town: 79 buildings, misses { "compound_castle": 1, "compound_temple_close": 1, "street": 436, "taken": 3726, "outline": 320, "relief": 12, "door": 18, "wet": 1, "row": 61 }, 4 faults
         prop hamlet_2: bench at (-529.8, 351.0) has its front to the wall of settlement_hamlet_2_b7
         prop hamlet_2: bench at (-544.2, 359.0) has its front to the wall of settlement_hamlet_2_b3
         hamlet_2 square: the stalls stand in no row
         hamlet_2 square: the stalls stand in no row
FAIL nothing loose, nothing askew: 7 faults { "wall": 1, "hamlet_2": 4, "prop": 2 }
SUMMARY 1 FAILED
```

No line with "off its land" is left; 8 faults on 3d04f91a1e (1230_180823), 7 here, none of the old kinds.

5 pass, 1 not; SCRIPT ERROR lines 0; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_every_script_loads | PASS | 182 | 3.0 | 2 |
| test_quarter_things | PASS | 129 | 3.1 | 2 |
| test_settlement_placement | **red** | 358 | 3.3 | 2 |
| test_towns_whole_old_empire_1 | PASS | 136 | 3.2 | 2 |
| zz_plan_dump.part1 | PASS | 176 | 3.2 | 2 |
| zz_plan_dump.round2 | PASS | 387 | 3.3 | 3 |

test_settlement_placement:
```
FAIL nothing loose, nothing askew: 7 faults { "wall": 1, "hamlet_2": 4, "prop": 2 }
SUMMARY 1 FAILED
```
