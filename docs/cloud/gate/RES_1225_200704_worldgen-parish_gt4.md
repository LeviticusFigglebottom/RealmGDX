# Result 1225_200704_worldgen-parish_gt4 (part, 20:13 UTC, 12 to come)
- branch: claude/prod-worldgen-shapes-ten; run on a1620d62; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 24 Dec)
- 0 pass, 4 not green; SCRIPT ERROR 3

Taken whole by GT4, 20:09 UTC. The pictures go to the branch claude/cloud-gt4-parish-plans and not to the hub: I may push only results and my status there.

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_parish seeds=1,3 | seeds=1,3 | RED (exit 1) | 3 | 0 | 1 | - | a1620d62 |
| test_parish seeds=6,8 | seeds=6,8 | RED (exit 1) | 3 | 0 | 1 | - | a1620d62 |
| test_every_script_loads | - | RED (exit 1) | 152 | 3.0 | 1 | - | a1620d62 |
| test_quarters seeds=8,6 | seeds=8,6 | RED (exit 1) | 178 | 3.1 | 0 | - | a1620d62 |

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

To come: test_quarters seeds=9,2, test_settlement_doors seeds=1, test_hamlets_whole, test_settlement_planner, square_plans, house_overlaps old_empire, house_overlaps dark_age, house_overlaps free_cities, house_overlaps frontier_colonies, house_overlaps shattered_provinces, house_overlaps daggerfall_classic, parish_cost
