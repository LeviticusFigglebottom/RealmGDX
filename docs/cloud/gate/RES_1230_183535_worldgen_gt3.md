# Result 1230_183535_worldgen_gt3 (part, 1 to come, 18:49 UTC, by GT3)
- branch: claude/prod-worldgen-five-try6 @ 3791fd3bf; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**Still GT3's, running or waiting: test_every_script_loads.** Whoever takes one of these: name it in your RES file, and it leaves this list.

**Mine are zz_plan_dump (both halves) and test_every_script_loads.** Free: test_towns_on_river, zz_survey, test_seat_in_reach.

**zz_plan_dump: 20 plans, SCRIPT ERROR lines: 0.** The archive: branch `claude/cloud-gt3-plans`, `docs/cloud/gate/files/plans_1230_183535.tar.gz`. Every line with DUMP, "  A ", misses and TIME, uncut (the audit's lines and the misses stand before the DUMP of their town):

```
  misses { "taken": 3521, "street": 313, "door": 10, "wet": 93, "outline": 150, "row": 86, "wall_wet": 1 }
DUMP old_empire:1:5 settlement_hamlet_4 Fenothas city of clanfolk, 113 houses, 11 quarters, ruled by realm, river 102 m, water 999 m, walls 99, wealth 3
  misses { "taken": 2294, "street": 192, "door": 7, "outline": 202, "row": 61 }
DUMP old_empire:1:5 settlement_hamlet_5 Rosiador town of clanfolk, 62 houses, 6 quarters, ruled by -, river 2351 m, water 999 m, walls 0, wealth 3
TIME 93527 ms
  misses { "compound_temple_close": 1, "taken": 3261, "street": 342, "door": 3, "outline": 209, "row": 88, "wall_road": 1 }
DUMP old_empire:2:5 settlement_hamlet_4 Eviric town of clanfolk, 60 houses, 6 quarters, ruled by realm, river 1519 m, water 999 m, walls 82, wealth 3
  misses { "taken": 3023, "street": 370, "door": 12, "outline": 124, "wet": 22, "row": 58 }
DUMP old_empire:2:5 settlement_hamlet_5 Pelluric city of hearthfolk, 117 houses, 12 quarters, ruled by -, river 93 m, water 999 m, walls 104, wealth 3
TIME 120343 ms
  A gate hamlet_4: 39 degrees off its road
  misses { "taken": 3606, "street": 532, "door": 9, "wet": 58, "outline": 129, "relief": 2, "row": 83 }
DUMP free_cities:1:5 settlement_hamlet_4 Wilowyn city of fjordfolk, 146 houses, 14 quarters, ruled by realm, river 96 m, water 999 m, walls 125, wealth 3
  misses { "taken": 1859, "street": 200, "door": 10, "outline": 82, "row": 71 }
DUMP free_cities:1:5 settlement_hamlet_5 Fenunmere town of hearthfolk, 77 houses, 7 quarters, ruled by -, river 2823 m, water 999 m, walls 0, wealth 3
TIME 50571 ms
  misses { "taken": 4867, "street": 576, "door": 30, "wet": 93, "row": 227, "outline": 40, "wall_wet": 5 }
DUMP free_cities:2:5 settlement_hamlet_4 Halilmere city of imperial, 153 houses, 14 quarters, ruled by realm, river 89 m, water 999 m, walls 128, wealth 3
  misses { "taken": 2077, "street": 170, "outline": 126, "door": 9, "row": 79, "wall_road": 2 }
DUMP free_cities:2:5 settlement_hamlet_5 Caelenmere town of clanfolk, 72 houses, 7 quarters, ruled by -, river 120 m, water 999 m, walls 92, wealth 3
TIME 49953 ms
  misses { "compound_temple_close": 1, "taken": 2125, "street": 238, "outline": 145, "door": 3, "row": 14 }
DUMP frontier_colonies:1:5 settlement_hamlet_4 Fenothas town of clanfolk, 53 houses, 5 quarters, ruled by realm, river 139 m, water 999 m, walls 79, wealth 2
  misses { "taken": 2329, "street": 151, "door": 12, "outline": 50, "row": 36 }
DUMP frontier_colonies:1:5 settlement_hamlet_5 Ashilwyn town of hearthfolk, 46 houses, 5 quarters, ruled by -, river 2699 m, water 999 m, walls 0, wealth 2
TIME 48598 ms
  misses { "taken": 2946, "street": 257, "outline": 214, "door": 1, "row": 68 }
DUMP frontier_colonies:2:5 settlement_hamlet_4 Halilmere town of hearthfolk, 55 houses, 5 quarters, ruled by -, river 1401 m, water 999 m, walls 89, wealth 2
  misses { "street": 207, "taken": 1614, "door": 5, "wet": 64, "outline": 90, "row": 11 }
DUMP frontier_colonies:2:5 settlement_hamlet_5 Elorthas town of imperial, 63 houses, 5 quarters, ruled by -, river 82 m, water 82 m, walls 72, wealth 2
TIME 95758 ms
  misses { "taken": 1768, "street": 168, "outline": 55, "door": 6, "row": 20 }
DUMP dark_age:1:5 settlement_hamlet_4 Ashilwyn town of hearthfolk, 63 houses, 6 quarters, ruled by -, river 140 m, water 999 m, walls 0, wealth 3
  misses { "street": 301, "taken": 3049, "door": 9, "outline": 38, "relief": 49, "row": 134 }
DUMP dark_age:1:5 settlement_hamlet_5 Wilowyn city of hearthfolk, 123 houses, 11 quarters, ruled by realm, river 2327 m, water 999 m, walls 108, wealth 3
TIME 109753 ms
  misses { "taken": 2764, "street": 260, "outline": 182, "door": 5, "wet": 55, "row": 42 }
DUMP dark_age:2:5 settlement_hamlet_4 Elorthas town of hearthfolk, 64 houses, 6 quarters, ruled by realm, river 94 m, water 999 m, walls 86, wealth 3
  A wall hamlet_5: a gap of 7.4 m at (-358, -3070)
  A wall hamlet_5: a gap of 7.3 m at (-365, -3066)
  misses { "taken": 2138, "door": 10, "street": 203, "outline": 37, "wet": 47, "row": 22, "wall_house": 1 }
DUMP dark_age:2:5 settlement_hamlet_5 Halilmere town of imperial, 72 houses, 6 quarters, ruled by -, river 84 m, water 999 m, walls 85, wealth 3
TIME 54707 ms
  misses { "taken": 3420, "street": 394, "door": 11, "wet": 44, "outline": 51, "row": 27, "relief": 3, "wall_road": 2, "wall_wet": 1 }
DUMP shattered_provinces:1:5 settlement_hamlet_4 Zanuven city of fjordfolk, 127 houses, 12 quarters, ruled by -, river 88 m, water 354 m, walls 103, wealth 3
  misses { "compound_temple_close": 1, "taken": 2163, "street": 307, "outline": 135, "door": 14, "row": 22 }
DUMP shattered_provinces:1:5 settlement_hamlet_5 Bramilholt town of fjordfolk, 66 houses, 6 quarters, ruled by realm, river 1991 m, water 740 m, walls 89, wealth 3
TIME 45505 ms
  A way hamlet_4: the gate's floor lies 0.23 m off its road at (154, -1687)
  misses { "street": 304, "taken": 3470, "door": 19, "outline": 71, "wet": 56, "row": 67, "wall_road": 3 }
DUMP shattered_provinces:3:5 settlement_hamlet_4 Norarwick city of clanfolk, 125 houses, 11 quarters, ruled by realm, river 112 m, water 919 m, walls 109, wealth 3
  misses { "taken": 2266, "street": 242, "door": 12, "outline": 191, "row": 82, "wall_road": 2 }
DUMP shattered_provinces:3:5 settlement_hamlet_5 Zanodor town of clanfolk, 61 houses, 6 quarters, ruled by -, river 129 m, water 999 m, walls 93, wealth 3
TIME 91515 ms
```

2 pass, 0 not; SCRIPT ERROR lines 0; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| zz_plan_dump.part1 | PASS | 412 | 3.3 | 1 |
| zz_plan_dump.part2 | PASS | 457 | 3.3 | 2 |
