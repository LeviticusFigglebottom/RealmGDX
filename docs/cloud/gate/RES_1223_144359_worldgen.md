# Result 1223_144359_worldgen (part, 5 to come, 14:50 UTC, by GT3)
- branch: claude/prod-worldgen-water @ d2c1757f6; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**test_great_water does not parse on d2c1757f: line 128 uses `RegionPlanInputs`, which nothing declares** (it is no class_name; test_region_plan.gd:7 has `const RegionPlanInputs := preload("res://world/region/region_plan_inputs.gd")`). All four runs end after 2 s with it. Rows named REPAIRED_COPY are the same file with that one line added, a scratch copy of mine that is not committed.

**test_region_plan: only the three RGN-D3 digests differ,** as a new great water must change them; a second run follows for the values.

0 pass, 5 not; SCRIPT ERROR 4; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_great_water_seeds_1_plant_dry | **red** | 2 | 0 | 3 |
| test_great_water_seeds_1_plant_mountain | **red** | 2 | 0 | 3 |
| test_great_water_seeds_1_plant_puddle | **red** | 2 | 0 | 3 |
| test_great_water_seeds_3 | **red** | 2 | 0 | 3 |
| test_region_plan | **red** | 74 | 1.9 | 3 |

test_great_water_seeds_1_plant_dry:
```
SCRIPT ERROR: Parse Error: Identifier "RegionPlanInputs" not declared in the current scope.
```

test_great_water_seeds_1_plant_mountain:
```
SCRIPT ERROR: Parse Error: Identifier "RegionPlanInputs" not declared in the current scope.
```

test_great_water_seeds_1_plant_puddle:
```
SCRIPT ERROR: Parse Error: Identifier "RegionPlanInputs" not declared in the current scope.
```

test_great_water_seeds_3:
```
SCRIPT ERROR: Parse Error: Identifier "RegionPlanInputs" not declared in the current scope.
```

test_region_plan:
```
  [FAIL] [RGN-D3] golden digest seed1_default (Linux-measured) -- expected 0b16e02d83d4bcc0e6c169ef22365fd51783602ffd5577e1ddd4592f2bd0adef got 4f2aa7c4593fce190a96bc68aeb978c18ffcfbf0ef6875167d0659c2db99f59b
  [FAIL] [RGN-D3] golden digest seed7_default (Linux-measured) -- expected 101ba0990fd39ec33041838590467d382d80f7e243f99a96d839f99005a33b0e got d69af30532b482c2f9d55ea9bacdddaf3f6feabb900f67791e09f69fc351dd84
  [FAIL] [RGN-D3] golden digest seed424242_tiny_cold (Linux-measured) -- expected 11388b112afe50820efcb299062e47679d7fcdc1e4e248ffaaeef47c967276df got 064d8ca06cab05f232e9a6579b6e726a9204a61671012147d4c8c659ae5692bd
```
