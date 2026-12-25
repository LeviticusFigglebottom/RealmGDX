# Result 1225_200704_worldgen-parish_gt6 (part, 1 to come, by GT6)
- branch: claude/prod-worldgen-shapes-ten @ a1620d62; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **0 pass, 3 red, 1 to come**; SCRIPT ERROR lines: 3; leak or orphan lines: 0

**Taken by GT6, 20:07 UTC: test_parish seeds=1,3 and seeds=6,8; test_every_script_loads; test_quarters seeds=8,6.** All else is free: test_quarters seeds=9,2, settlement_doors, hamlets_whole, settlement_planner, parish_cost, house_overlaps, square_plans. (The pictures of square_plans I could not lay where you ask for them: GT6 writes on the hub only its STATUS and its results.)

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_parish -- seeds=1,3 | a1620d62 | **FAIL** rc=1 | 2 | 0.0 | 1 |
| test_parish -- seeds=6,8 | a1620d62 | **FAIL** rc=1 | 2 | 0.0 | 1 |
| test_every_script_loads | a1620d62 | **FAIL** rc=1 | 140 | 3.2 | 1 |

**test_parish -- seeds=1,3** @ a1620d62 (rc=1, 2 s)
```
SCRIPT ERROR: Parse Error: Expression is of type "TownLife" so it can't be of type "Node".
```

test_parish -- seeds=1,3 @ a1620d62, lines asked for:
```
SCRIPT ERROR: Parse Error: Expression is of type "TownLife" so it can't be of type "Node".
```

**test_parish -- seeds=6,8** @ a1620d62 (rc=1, 2 s)
```
SCRIPT ERROR: Parse Error: Expression is of type "TownLife" so it can't be of type "Node".
```

test_parish -- seeds=6,8 @ a1620d62, lines asked for:
```
SCRIPT ERROR: Parse Error: Expression is of type "TownLife" so it can't be of type "Node".
```

**test_every_script_loads** @ a1620d62 (rc=1, 140 s)
```
SCRIPT ERROR: Parse Error: Expression is of type "TownLife" so it can't be of type "Node".
FAIL ES0 3424 scripts load  [res://world/settlement/tests/test_parish.gd]
```
