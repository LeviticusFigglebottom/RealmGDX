# Result 1231_190846_worldgen-plans-p4_gt4 (part, 19:22 UTC, 3 to come)
- branch: claude/prod-worldgen-five-try14-p4; run on 6ab138cb; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 31 Dec)
- 2 pass, 0 not green; SCRIPT ERROR 0

The FIRST plan (old_empire:1:5: hamlets 4 and 5) is there: branch claude/cloud-gt4-plans, docs/cloud/gate/files/plans_1231_190846_worldgen-plans-p4_a.tar.gz. The other two follow as plans_1231_190846_worldgen-plans-p4.tar.gz (all three in one).

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| zz_plan_dump old_empire:1:5 | old_empire:1:5 | PASS | 196 | 3.2 | 0 | - | 6ab138cb |
| zz_plan_dump old_empire:3:5 | old_empire:3:5 | PASS | 346 | 3.2 | 0 | - | 6ab138cb |

zz_plan_dump old_empire:1:5, the lines asked for:
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org
  misses { "taken": 3490, "street": 448, "outline": 208, "door": 14, "wet": 26, "row": 107, "wall_wet": 3 }
DUMP old_empire:1:5 settlement_hamlet_4 Fenothas city of clanfolk, 112 houses, 9 quarters, ruled by realm, river 102 m, water 999 m, walls 93, wealth 3
  misses { "taken": 2562, "street": 235, "door": 19, "outline": 153, "row": 80 }
DUMP old_empire:1:5 settlement_hamlet_5 Rosiador town of clanfolk, 61 houses, 6 quarters, ruled by -, river 1208 m, water 921 m, walls 0, wealth 3
TIME 135721 ms
```

zz_plan_dump old_empire:3:5, the lines asked for:
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org
  misses { "street": 284, "taken": 1726, "outline": 142, "door": 2, "row": 3 }
DUMP old_empire:3:5 settlement_hamlet_4 Ulobrook town of fjordfolk, 63 houses, 6 quarters, ruled by -, river 131 m, water 999 m, walls 0, wealth 3
  misses { "taken": 3432, "street": 258, "door": 27, "outline": 136, "relief": 23, "row": 113, "wall_road": 2 }
DUMP old_empire:3:5 settlement_hamlet_5 Ulormund city of clanfolk, 200 houses, 14 quarters, ruled by realm, river 2781 m, water 999 m, walls 148, wealth 3
TIME 248051 ms
```

To come: zz_plan_dump free_cities:3:5, zz_dbg7, zz_dbg6
