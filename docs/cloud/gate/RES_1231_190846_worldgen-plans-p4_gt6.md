# Result 1231_190846_worldgen-plans-p4_gt6 (part, 1 to come, by GT6)
- branch: claude/prod-worldgen-five-try14-p4 @ 6ab138cb; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **3 pass, 0 red, 1 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

taken by GT6: all three (the plan dump, zz_dbg7, zz_dbg6), 19:09 UTC. The plans come on **claude/cloud-gt6-plans**, since GT6 may not push to GT3s branch.

**The first plans are there: branch `claude/cloud-gt6-plans` fc0ac2e66a, `docs/cloud/gate/files/plans_1231_190846.tar.gz`** (old_empire:1:5: Fenothas and Rosiador). **The other two journeys (free_cities:3:5, old_empire:3:5): plans_1231_190846b.tar.gz on the same branch, d51d114cf2.**

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| zz_plan_dump.gd -- old_empire:1:5 | 6ab138cb | pass | 137 | 3.4 | 0 |
| zz_dbg6.gd | 6ab138cb | pass | 116 | 3.4 | 0 |
| zz_plan_dump.gd -- free_cities:3:5 old_empire:3:5 | 6ab138cb | pass | 237 | 3.4 | 0 |

zz_plan_dump.gd -- old_empire:1:5 @ 6ab138cb, lines asked for:
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org
  misses { "taken": 3490, "street": 448, "outline": 208, "door": 14, "wet": 26, "row": 107, "wall_wet": 3 }
DUMP old_empire:1:5 settlement_hamlet_4 Fenothas city of clanfolk, 112 houses, 9 quarters, ruled by realm, river 102 m, water 999 m, walls 93, wealth 3
  misses { "taken": 2562, "street": 235, "door": 19, "outline": 153, "row": 80 }
DUMP old_empire:1:5 settlement_hamlet_5 Rosiador town of clanfolk, 61 houses, 6 quarters, ruled by -, river 1208 m, water 921 m, walls 0, wealth 3
TIME 88538 ms
```

zz_dbg6.gd @ 6ab138cb, lines asked for:
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org
A Ashebrook hamlet [] miss { "street": 18, "taken": 1347 }
G -2679.0  52.0 . 52.1 . 52.1 . 52.1 . 52.1 . 52.1 . 52.1 . 52.1 . 52.1 . 52.1 . 52.1 . 52.1 . 52.1 . 52.1 . 52.1 . 52.1 . 52.1 . 52.1 . 52.1 . 52.1 . 52.1 .
G -2677.0  52.0 . 52.0 . 52.1 . 52.1 . 52.1 . 52.1 . 52.1 . 52.1 . 52.1 . 52.1 . 52.1 . 52.1 . 52.1 . 52.1 . 52.1 . 52.1 . 52.1 . 52.1 . 52.1 . 52.1 . 52.1 .
G -2675.0  52.0 . 52.0 . 52.0 . 52.1 . 52.1 . 52.1 . 52.1 . 52.1 . 52.1 . 52.1 . 52.1 . 52.1 . 52.1 . 52.1 . 52.1 . 52.1 . 52.1 . 52.1 . 52.1 . 52.1 . 52.1 .
G -2673.0  51.9 . 52.0 . 52.0 . 52.0 . 52.0 . 52.1 . 52.1 . 52.1 . 52.1 . 52.1 . 52.1 . 52.1 . 52.1 . 52.1 . 52.1 . 52.1 . 52.1 . 52.1 . 52.1 . 52.1 . 52.1 .
G -2671.0  51.9 . 51.9 . 52.0 . 52.0 . 52.0 . 52.0 . 52.0 . 52.1 . 52.1 . 52.1 . 52.1 . 52.1 . 52.1 . 52.1 . 52.1 . 52.1 . 52.1 . 52.1 . 52.1 . 52.1 . 52.1 .
G -2669.0  51.7 . 51.8 . 51.9 . 51.9 . 52.0 . 52.0 . 52.0 . 52.0 . 52.0 . 52.1 . 52.1 . 52.1 . 52.1 . 52.1 . 52.1 . 52.1 . 52.1 . 52.1 . 52.1 . 52.1 . 52.1 .
G -2667.0  51.6 . 51.7 . 51.7 . 51.8 . 51.9 . 51.9 . 52.0 . 52.0 . 52.0 . 52.0 . 52.0 . 52.1 . 52.1 . 52.1 . 52.1 . 52.1 . 52.1 . 52.1 . 52.1 . 52.1 . 52.1 .
G -2665.0  51.4 . 51.5 . 51.6 . 51.7 . 51.8 . 51.8 . 51.9 . 51.9 . 52.0 . 52.0 . 52.0 . 52.0 . 52.0 . 52.1 . 52.1 . 52.1 . 52.1 . 52.1 . 52.1 . 52.1 . 52.1 .
G -2663.0  50.9 r 51.4 . 51.5 . 51.5 . 51.6 . 51.7 . 51.8 . 51.9 . 51.9 . 52.0 . 52.0 . 52.0 . 52.0 . 52.0 . 52.0 . 52.0 . 52.1 . 52.1 . 52.1 . 52.1 . 52.1 .
G -2661.0 ~49.9 r 50.7 r 51.3 . 51.4 . 51.5 . 51.6 . 51.6 . 51.7 . 51.8 . 51.9 . 51.9 . 52.0 . 52.0 . 52.0 . 52.0 . 52.0 . 52.0 . 52.0 . 52.0 . 52.0 . 52.0 .
G -2659.0 ~48.8 r~49.7 r 50.7 r 51.2 r 51.3 . 51.4 . 51.5 . 51.6 . 51.7 . 51.8 . 51.8 . 51.9 . 51.9 . 52.0 . 52.0 . 52.0 . 52.0 . 52.0 . 52.0 . 52.0 . 52.0 .
G -2657.0 ~48.2 r~48.8 r~49.8 r 50.6 r 51.1 r 51.2 . 51.3 . 51.4 . 51.5 . 51.6 . 51.7 . 51.8 . 51.8 . 51.9 . 51.9 . 51.9 . 52.0 . 52.0 . 52.0 . 52.0 . 52.0 .
G -2655.0 ~47.9 r~48.1 r~48.8 r~49.6 r 50.3 r 50.8 r 51.1 . 51.2 . 51.3 . 51.4 . 51.5 . 51.6 . 51.7 . 51.8 . 51.8 . 51.9 . 51.9 . 51.9 . 51.9 . 51.9 . 51.9 .
G -2653.0 ~48.3 r~47.9 r~48.0 r~48.4 r~49.0 r~49.7 r 50.4 r 51.0 . 51.1 . 51.2 . 51.3 . 51.4 . 51.5 . 51.6 . 51.7 . 51.7 . 51.8 . 51.8 . 51.8 . 51.8 . 51.8 .
G -2651.0 ~49.5 r~48.6 r~47.9 r~47.9 r~48.0 r~48.4 r~49.1 r 50.1 r 50.9 r 51.0 . 51.1 . 51.2 . 51.3 . 51.4 . 51.5 . 51.6 . 51.6 . 51.7 . 51.7 . 51.7 . 51.7 .
G -2649.0  50.5 r~49.7 r~48.6 r~47.8 r~47.8 r~47.9 r~48.0 r~48.8 r~49.8 r 50.7 r 50.9 . 51.0 . 51.1 . 51.2 . 51.3 . 51.4 . 51.5 . 51.5 . 51.6 . 51.6 . 51.6 .
G -2647.0  50.9 r 50.3 r~49.2 r~48.2 r~47.8 r~47.8 r~47.8 r~48.0 r~48.7 r~49.5 r 50.4 r 50.9 . 50.9 . 51.0 . 51.1 . 51.1 . 51.2 . 51.3 . 51.4 . 51.4 . 51.5 .
```

zz_plan_dump.gd -- free_cities:3:5 old_empire:3:5 @ 6ab138cb, lines asked for:
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org
  misses { "taken": 2130, "street": 250, "door": 9, "outline": 71, "row": 67 }
DUMP free_cities:3:5 settlement_hamlet_4 Varunmar town of clanfolk, 73 houses, 6 quarters, ruled by -, river 273 m, water 999 m, walls 0, wealth 3
  misses { "taken": 3836, "door": 27, "street": 387, "row": 272, "outline": 71, "wall_house": 2 }
DUMP free_cities:3:5 settlement_hamlet_5 Fenedor city of imperial, 287 houses, 15 quarters, ruled by realm, river 226 m, water 999 m, walls 365, wealth 3
TIME 95991 ms
  misses { "street": 284, "taken": 1726, "outline": 142, "door": 2, "row": 3 }
DUMP old_empire:3:5 settlement_hamlet_4 Ulobrook town of fjordfolk, 63 houses, 6 quarters, ruled by -, river 131 m, water 999 m, walls 0, wealth 3
  misses { "taken": 3432, "street": 258, "door": 27, "outline": 136, "relief": 23, "row": 113, "wall_road": 2 }
DUMP old_empire:3:5 settlement_hamlet_5 Ulormund city of clanfolk, 200 houses, 14 quarters, ruled by realm, river 2781 m, water 999 m, walls 148, wealth 3
TIME 80054 ms
```
