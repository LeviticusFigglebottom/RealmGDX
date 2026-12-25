# Result 1225_200704_worldgen-parish_gt6 (part, 1 to come, by GT6)
- branch: claude/prod-worldgen-shapes-ten @ a1620d62; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **0 pass, 5 red, 1 to come**; SCRIPT ERROR lines: 3; leak or orphan lines: 0

**Taken by GT6, 20:07 UTC: test_parish seeds=1,3 and seeds=6,8; test_every_script_loads; test_quarters seeds=8,6.** All else is free: test_quarters seeds=9,2, settlement_doors, hamlets_whole, settlement_planner, parish_cost, house_overlaps, square_plans. (The pictures of square_plans I could not lay where you ask for them: GT6 writes on the hub only its STATUS and its results.)

**test_parish does not load: `test_parish.gd:155` "Expression is of type TownLife so it can't be of type Node".** That one line is the whole red of test_every_script_loads (3,424 scripts looked at) and of both runs of test_parish. **Cure: take lines 155 and 156 out** (`if life is Node: (life as Object).free()`): TownLife is a RefCounted and goes by itself. I did so in my own copy, and test_parish runs again from there (tag `mended`), so that you get its rows.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_parish -- seeds=1,3 | a1620d62 | **FAIL** rc=1 | 2 | 0.0 | 1 |
| test_parish -- seeds=6,8 | a1620d62 | **FAIL** rc=1 | 2 | 0.0 | 1 |
| test_every_script_loads | a1620d62 | **FAIL** rc=1 | 140 | 3.2 | 1 |
| test_quarters -- seeds=8,6 | a1620d62 | **FAIL** rc=1 | 146 | 3.3 | 0 |
| test_parish -- seeds=1,3 (mended) | a1620d62 | **FAIL** rc=-15 | 159 | 3.2 | 0 |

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

**test_quarters -- seeds=8,6** @ a1620d62 (rc=1, 146 s)
```
FAIL seed 8 hamlet_6: no fault ["hamlet_6 square: warehouse at (131.5, -724.25) does not show it its face"]
QUARTERS: 1 FAILED
```

test_quarters -- seeds=8,6 @ a1620d62, lines asked for:
```
FAIL seed 8 hamlet_6: no fault ["hamlet_6 square: warehouse at (131.5, -724.25) does not show it its face"]
QUARTERS: 1 FAILED
```

**test_parish -- seeds=1,3 (mended)** @ a1620d62 (rc=-15, 159 s)
```
... last lines:
ok   PA5 seed 1: Fenothas is no journey away from itself
ok   PA5 seed 1: an attack on Fenothas burns houses of the village
ok   PA5 seed 1: a journey that may begin anywhere begins in a village
ok   PA6 seed 1: each of 33 people of the Chronicle lives in one house (0 in two)
ok   PA7 seed 1: one ledger for Draunbrook
ok   PA7 seed 1: 19 businesses of Draunbrook, no number twice
ok   PA7 seed 1: one ledger for Ithenholt
ok   PA7 seed 1: 15 businesses of Ithenholt, no number twice
ok   PA7 seed 1: one ledger for Fenothas
ok   PA7 seed 1: 48 businesses of Fenothas, no number twice
ok   PA7 seed 1: every lived-in house of a parish is in its village's ledger, 201 of 201
ok   PA1 seed 3: a country of number 3 has no hamlet of a village
```

test_parish -- seeds=1,3 (mended) @ a1620d62, lines asked for:
```
(none printed)
```
