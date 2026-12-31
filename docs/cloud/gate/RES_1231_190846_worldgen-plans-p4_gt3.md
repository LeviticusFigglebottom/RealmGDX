# Result 1231_190846_worldgen-plans-p4_gt3 (part, 2 to come, 19:13 UTC, by GT3)
- branch: claude/prod-worldgen-five-try14-p4 @ 6ab138cb7; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**Still GT3's, running or waiting: zz_dbg6, zz_dbg7.** Whoever takes one of these: name it in your RES file, and it leaves this list.

```

```

**The first plan (old_empire, seed 5, country 1:5) lies on `claude/cloud-gt3-plans`: docs/cloud/gate/files/plans_1231_190846_a.tar.gz** (two towns). The other two follow as _b and _c.

**Every line, whole, of the runs that have ended:**

zz_plan_dump.free_cities_3_5
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org

  misses { "taken": 2130, "street": 250, "door": 9, "outline": 71, "row": 67 }
DUMP free_cities:3:5 settlement_hamlet_4 Varunmar town of clanfolk, 73 houses, 6 quarters, ruled by -, river 273 m, water 999 m, walls 0, wealth 3
  misses { "taken": 3836, "door": 27, "street": 387, "row": 272, "outline": 71, "wall_house": 2 }
DUMP free_cities:3:5 settlement_hamlet_5 Fenedor city of imperial, 287 houses, 15 quarters, ruled by realm, river 226 m, water 999 m, walls 365, wealth 3
TIME 86870 ms
```

zz_plan_dump.old_empire_1_5
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org

  misses { "taken": 3490, "street": 448, "outline": 208, "door": 14, "wet": 26, "row": 107, "wall_wet": 3 }
DUMP old_empire:1:5 settlement_hamlet_4 Fenothas city of clanfolk, 112 houses, 9 quarters, ruled by realm, river 102 m, water 999 m, walls 93, wealth 3
  misses { "taken": 2562, "street": 235, "door": 19, "outline": 153, "row": 80 }
DUMP old_empire:1:5 settlement_hamlet_5 Rosiador town of clanfolk, 61 houses, 6 quarters, ruled by -, river 1208 m, water 921 m, walls 0, wealth 3
TIME 71098 ms
```

zz_plan_dump.old_empire_3_5
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org

  misses { "street": 284, "taken": 1726, "outline": 142, "door": 2, "row": 3 }
DUMP old_empire:3:5 settlement_hamlet_4 Ulobrook town of fjordfolk, 63 houses, 6 quarters, ruled by -, river 131 m, water 999 m, walls 0, wealth 3
  misses { "taken": 3432, "street": 258, "door": 27, "outline": 136, "relief": 23, "row": 113, "wall_road": 2 }
DUMP old_empire:3:5 settlement_hamlet_5 Ulormund city of clanfolk, 200 houses, 14 quarters, ruled by realm, river 2781 m, water 999 m, walls 148, wealth 3
TIME 83943 ms
```

3 pass, 0 not; SCRIPT ERROR lines 0; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| zz_plan_dump.free_cities_3_5 | PASS | 124 | 3.3 | 2 |
| zz_plan_dump.old_empire_1_5 | PASS | 109 | 3.2 | 1 |
| zz_plan_dump.old_empire_3_5 | PASS | 120 | 3.2 | 2 |
