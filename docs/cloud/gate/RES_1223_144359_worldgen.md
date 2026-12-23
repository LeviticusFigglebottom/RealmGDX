# Result 1223_144359_worldgen (part, 4 to come, 14:48 UTC, by GT3)
- branch: claude/prod-worldgen-water @ d2c1757f6; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

0 pass, 2 not; SCRIPT ERROR 2; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_great_water_seeds_1_plant_mountain | **red** | 2 | 0 | 3 |
| test_great_water_seeds_3 | **red** | 2 | 0 | 3 |

test_great_water_seeds_1_plant_mountain:
```
SCRIPT ERROR: Parse Error: Identifier "RegionPlanInputs" not declared in the current scope.
```

test_great_water_seeds_3:
```
SCRIPT ERROR: Parse Error: Identifier "RegionPlanInputs" not declared in the current scope.
```
