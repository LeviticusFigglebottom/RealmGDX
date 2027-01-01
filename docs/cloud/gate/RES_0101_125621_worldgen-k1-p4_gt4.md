# Result 0101_125621_worldgen-k1-p4_gt4 (part, 13:04 UTC, 1 to come)
- branch: claude/prod-worldgen-five-try51-p4; run on a8ecbedf; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 31 Dec)
- 1 pass, 0 not green; SCRIPT ERROR 0

**GT4 has both counts.**

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| zz_plan_dump | dark_age:3:5 frontier_colonies:1:5 free_cities:1:5 | PASS | 322 | 3.6 | 0 | - | a8ecbedf |

zz_plan_dump, the lines asked for:
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org
  misses { "taken": 3521, "street": 358, "door": 20, "outline": 38, "row": 167, "relief": 7, "wet": 4, "cut_road": 3, "wall_road": 1 }
DUMP dark_age:3:5 settlement_hamlet_4 Zanodor city of clanfolk, 197 houses, 15 quarters, ruled by realm, river 110 m, water 999 m, walls 148, wealth 3
  misses { "taken": 3226, "street": 361, "door": 12, "outline": 251, "row": 108 }
DUMP dark_age:3:5 settlement_hamlet_5 Yrestead town of clanfolk, 67 houses, 5 quarters, ruled by -, river 128 m, water 999 m, walls 88, wealth 3
TIME 129079 ms
  misses { "taken": 2514, "street": 271, "door": 7, "wet": 29, "outline": 208, "row": 31, "wall_wet": 1 }
DUMP frontier_colonies:1:5 settlement_hamlet_4 Fenothas town of clanfolk, 58 houses, 4 quarters, ruled by realm, river 100 m, water 999 m, walls 89, wealth 2
  misses { "street": 209, "taken": 1990, "door": 10, "outline": 127, "wet": 12, "row": 51 }
DUMP frontier_colonies:1:5 settlement_hamlet_5 Ashilwyn town of hearthfolk, 58 houses, 5 quarters, ruled by -, river 99 m, water 999 m, walls 0, wealth 2
TIME 88015 ms
  misses { "taken": 3924, "street": 437, "door": 13, "wet": 10, "outline": 42, "row": 108, "cut_road": 1, "wall_wet": 3 }
DUMP free_cities:1:5 settlement_hamlet_4 Wilowyn city of fjordfolk, 256 houses, 13 quarters, ruled by realm, river 96 m, water 999 m, walls 173, wealth 3
  misses { "street": 177, "taken": 1874, "door": 9, "outline": 55, "row": 79 }
DUMP free_cities:1:5 settlement_hamlet_5 Fenunmere town of hearthfolk, 89 houses, 7 quarters, ruled by -, river 2823 m, water 999 m, walls 0, wealth 3
TIME 56157 ms
```

To come: zz_bio5
