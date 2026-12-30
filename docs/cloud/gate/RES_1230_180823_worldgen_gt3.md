# Result 1230_180823_worldgen_gt3 (final, 18:26 UTC, by GT3)
- branch: claude/prod-worldgen-five-try4 @ 3d04f91a1; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**Mine are zz_plan_dump, test_every_script_loads and test_settlement_placement;** the survey and test_towns_on_river are GT4's, who claimed them first.

**Against ad3057bb0c (1230_175015):** the campfire and the well that stood alone and the overlapping wall pieces are gone; new are a gate 22 degrees off its road (old_empire hamlet_4) and a gap of 9.1 m in a wall (free_cities hamlet_4). Two cities hold fewer houses: Fenothas 112 (140 before), Wilowyn of free_cities 139 (153).

**zz_plan_dump: 10 plans, SCRIPT ERROR lines: 0.** The archive: branch `claude/cloud-gt3-plans`, `docs/cloud/gate/files/plans_1230_180823.tar.gz`. Every line with DUMP, "  A ", misses and TIME, uncut (the audit's lines and the misses stand before the DUMP of their town):

```
  A gate hamlet_4: 22 degrees off its road
  A way hamlet_4: the gate's floor lies 0.22 m off its road at (-347, 1385)
  misses { "taken": 3343, "door": 11, "street": 281, "wet": 84, "outline": 135, "row": 77, "wall_road": 1 }
DUMP old_empire:1:5 settlement_hamlet_4 Fenothas city of clanfolk, 112 houses, 11 quarters, ruled by realm, river 102 m, water 999 m, walls 96, wealth 3
  misses { "street": 416, "taken": 2917, "wet": 65, "outline": 194, "door": 3, "row": 55 }
DUMP old_empire:1:5 settlement_hamlet_5 Rosiador town of clanfolk, 60 houses, 6 quarters, ruled by -, river 93 m, water 999 m, walls 0, wealth 3
TIME 77692 ms
  A wall hamlet_4: a gap of 9.1 m at (150, -1543)
  misses { "taken": 3545, "street": 430, "door": 10, "wet": 113, "outline": 116, "row": 100, "wall_road": 7, "wall_wet": 2 }
DUMP free_cities:1:5 settlement_hamlet_4 Wilowyn city of fjordfolk, 139 houses, 14 quarters, ruled by realm, river 96 m, water 999 m, walls 107, wealth 3
  misses { "taken": 1889, "street": 314, "door": 9, "wet": 154, "outline": 60, "row": 53 }
DUMP free_cities:1:5 settlement_hamlet_5 Fenunmere town of hearthfolk, 72 houses, 7 quarters, ruled by -, river 80 m, water 80 m, walls 0, wealth 3
TIME 42369 ms
  misses { "taken": 2201, "street": 219, "outline": 201, "wet": 116, "door": 2, "row": 12, "wall_house": 1, "wall_wet": 1 }
DUMP frontier_colonies:1:5 settlement_hamlet_4 Fenothas town of clanfolk, 63 houses, 5 quarters, ruled by realm, river 100 m, water 999 m, walls 102, wealth 2
  misses { "street": 249, "taken": 2036, "door": 5, "outline": 189, "wet": 63, "row": 50 }
DUMP frontier_colonies:1:5 settlement_hamlet_5 Ashilwyn town of hearthfolk, 47 houses, 5 quarters, ruled by -, river 99 m, water 999 m, walls 0, wealth 2
TIME 83259 ms
  A hamlet_4 square: 4 stalls, 6 are the least for a town
  misses { "taken": 1898, "street": 195, "door": 11, "wet": 97, "outline": 194, "row": 16 }
DUMP dark_age:1:5 settlement_hamlet_4 Ashilwyn town of hearthfolk, 65 houses, 6 quarters, ruled by -, river 91 m, water 999 m, walls 0, wealth 3
  misses { "street": 391, "taken": 2769, "door": 23, "outline": 150, "wet": 105, "relief": 89, "row": 85, "wall_road": 1, "wall_wet": 2 }
DUMP dark_age:1:5 settlement_hamlet_5 Wilowyn city of hearthfolk, 117 houses, 11 quarters, ruled by realm, river 85 m, water 96 m, walls 111, wealth 3
TIME 49266 ms
  A way hamlet_4: the gate's floor lies 0.23 m off its road at (154, -1687)
  misses { "taken": 3880, "street": 299, "door": 17, "outline": 166, "wet": 62, "row": 59 }
DUMP shattered_provinces:3:5 settlement_hamlet_4 Norarwick city of clanfolk, 117 houses, 11 quarters, ruled by realm, river 112 m, water 919 m, walls 120, wealth 3
  misses { "taken": 3067, "street": 271, "door": 11, "wet": 49, "outline": 240, "row": 78, "wall_road": 2 }
DUMP shattered_provinces:3:5 settlement_hamlet_5 Zanodor town of clanfolk, 63 houses, 6 quarters, ruled by -, river 97 m, water 97 m, walls 87, wealth 3
TIME 69734 ms
```

**test_settlement_placement, each settlement with faults and its lines, uncut:**

```
       seed 1 hamlet_1 fenfolk city: 160 buildings, misses { "taken": 4035, "street": 370, "door": 19, "outline": 156, "wet": 158, "relief": 72, "row": 137, "wall_road": 3, "wall_wet": 2 }, 1 faults
         way hamlet_1: the gate's floor lies -0.10 m off its road at (226, -822)
       seed 2 hamlet_1 clanfolk town: 99 buildings, misses { "compound_castle": 1, "street": 263, "taken": 2423, "door": 9, "outline": 106, "row": 73 }, 4 faults
         gate hamlet_1: at (-495, -456) not in line with its wall (80 degrees)
         wall hamlet_1: two pieces overlap at (-494, -459)
         wall hamlet_1: two pieces overlap at (-494, -460)
         gate hamlet_1: at (-493, -465) not in line with its wall (66 degrees)
       seed 2 hamlet_2 fenfolk town: 82 buildings, misses { "compound_castle": 1, "compound_temple_close": 1, "taken": 3513, "street": 449, "outline": 249, "door": 10, "relief": 37, "row": 44 }, 1 faults
         hamlet_2 square: 4 stalls, 6 are the least for a town
       seed 2 hamlet_1 forgefolk town: 94 buildings, misses { "taken": 2342, "street": 270, "outline": 116, "door": 7, "row": 50 }, 1 faults
         hamlet_1 square: 5 stalls, 6 are the least for a town
       seed 2 hamlet_2 canopy_kin town: 85 buildings, misses { "compound_castle": 1, "compound_temple_close": 1, "taken": 3295, "street": 440, "outline": 337, "door": 5, "relief": 23, "wet": 6, "row": 16 }, 1 faults
         hamlet_2 square: 4 stalls, 6 are the least for a town
FAIL nothing loose, nothing askew: 8 faults { "way": 1, "gate": 2, "wall": 2, "hamlet_2": 2, "hamlet_1": 1 }
SUMMARY 1 FAILED
```

3 pass, 1 not; SCRIPT ERROR lines 0; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_every_script_loads | PASS | 140 | 3.0 | 2 |
| test_settlement_placement | **red** | 321 | 3.2 | 2 |
| zz_plan_dump.part1 | PASS | 168 | 3.3 | 2 |
| zz_plan_dump.part2 | PASS | 243 | 3.3 | 2 |

test_settlement_placement:
```
FAIL nothing loose, nothing askew: 8 faults { "way": 1, "gate": 2, "wall": 2, "hamlet_2": 2, "hamlet_1": 1 }
SUMMARY 1 FAILED
```
