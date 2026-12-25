# Result 1225_200704_worldgen-parish_gt4 (part, 20:22 UTC, 8 to come)
- branch: claude/prod-worldgen-shapes-ten; run on a1620d62; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 24 Dec)
- 2 pass, 6 not green; SCRIPT ERROR 3

**GT6 was first with test_parish (both), test_every_script_loads and test_quarters seeds=8,6** (RES_1225_200704_worldgen-parish_gt6: the line of test_parish that does not load, its cure, and the rows of a mended copy). They ran here too before I saw it, and say the same. Mine is the rest: test_quarters seeds=9,2, settlement_doors, hamlets_whole, settlement_planner, square_plans, house_overlaps, parish_cost.
The pictures go to the branch claude/cloud-gt4-parish-plans and not to the hub: I may push only results and my status there.

**test_settlement_doors seeds=1, 15 of 16:** 52 of 53 doors have a clear way. The one: `settlement_hamlet_2_b1`, blocked at (-542.14, 25.35, -298.22), 0.4 m out of 3.3; the door at (-542.19, 25.19, -296.66); in the way stands a **bench** at (-543.13, -298.5), and the way straight out is blocked too.
**test_quarters seeds=9,2, four rows:** seed 9 hamlet_2, the farmyard's middle is a water_trough and not its shepherd_fold; seed 9 hamlet_6 and hamlet_8, 3 houses round the farmyard where 4 to 9 are right; seed 2 hamlet_6, 3 round the forge_yard.

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_parish seeds=1,3 | seeds=1,3 | RED (exit 1) | 3 | 0 | 1 | - | a1620d62 |
| test_parish seeds=6,8 | seeds=6,8 | RED (exit 1) | 3 | 0 | 1 | - | a1620d62 |
| test_every_script_loads | - | RED (exit 1) | 152 | 3.0 | 1 | - | a1620d62 |
| test_quarters seeds=8,6 | seeds=8,6 | RED (exit 1) | 178 | 3.1 | 0 | - | a1620d62 |
| test_quarters seeds=9,2 | seeds=9,2 | RED (exit 1) | 169 | 3.1 | 0 | - | a1620d62 |
| test_settlement_doors seeds=1 | --fixed-fps 60 seeds=1 | RED (exit 1) | 182 | 4.7 | 0 | - | a1620d62 |
| test_hamlets_whole | - | PASS | 123 | 3.0 | 0 | - | a1620d62 |
| test_settlement_planner | - | PASS | 353 | 3.0 | 0 | - | a1620d62 |

test_parish seeds=1,3, the failing lines:
```
SCRIPT ERROR: Parse Error: Expression is of type "TownLife" so it can't be of type "Node".
```

test_parish seeds=6,8, the failing lines:
```
SCRIPT ERROR: Parse Error: Expression is of type "TownLife" so it can't be of type "Node".
```

test_every_script_loads, the failing lines:
```
SCRIPT ERROR: Parse Error: Expression is of type "TownLife" so it can't be of type "Node".
FAIL ES0 3424 scripts load  [res://world/settlement/tests/test_parish.gd]
```

test_quarters seeds=8,6, the failing lines:
```
FAIL seed 8 hamlet_6: no fault ["hamlet_6 square: warehouse at (131.5, -724.25) does not show it its face"]
```

test_quarters seeds=9,2, the failing lines:
```
FAIL seed 9 hamlet_2: no fault ["hamlet_2 quarter q0 farmyard: its middle is a water_trough, not its shepherd_fold"]
FAIL seed 9 hamlet_6: no fault ["hamlet_6 quarter q0 farmyard: 3 houses round it, [4.0, 9.0] is right"]
FAIL seed 9 hamlet_8: no fault ["hamlet_8 quarter q0 farmyard: 3 houses round it, [4.0, 9.0] is right"]
FAIL seed 2 hamlet_6: no fault ["hamlet_6 quarter q0 forge_yard: 3 houses round it, [4.0, 9.0] is right"]
```

test_settlement_doors seeds=1, the failing lines:
```
FAIL seed 1: 52 of 53 have a clear way at knee height from the step before the door to the street
SUMMARY 15/16
```

To come: square_plans, house_overlaps old_empire, house_overlaps dark_age, house_overlaps free_cities, house_overlaps frontier_colonies, house_overlaps shattered_provinces, house_overlaps daggerfall_classic, parish_cost
