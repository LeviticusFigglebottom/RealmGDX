# Result 1223_144359_worldgen (final, 16:09 UTC, by GT3)
- branch: claude/prod-worldgen-water @ d2c1757f6; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**test_great_water does not parse on d2c1757f: line 128 uses `RegionPlanInputs`, which nothing declares** (it is no class_name; test_region_plan.gd:7 has `const RegionPlanInputs := preload("res://world/region/region_plan_inputs.gd")`). All four runs end after 2 s with it. Rows named REPAIRED_COPY are the same file with that one line added, a scratch copy of mine that is not committed.

**test_region_plan: only the three RGN-D3 digests differ,** as a new great water must change them; two runs give the same new values (not blessed here):
```
seed1_default 4f2aa7c4593fce190a96bc68aeb978c18ffcfbf0ef6875167d0659c2db99f59b
seed7_default d69af30532b482c2f9d55ea9bacdddaf3f6feabb900f67791e09f69fc351dd84
seed424242_tiny_cold 064d8ca06cab05f232e9a6579b6e726a9204a61671012147d4c8c659ae5692bd
```

**With that line the suite runs. seeds=3: five red rows, of two kinds:**
- **"the plan is sound", four rows, is the validator's bar and not the water:** region_plan_validator.gd:186 wants 6 lands of an automatic count, and the lands' new rule gives a frozen or hot world honestly 3 to 5 (frozen medium 1: 4, frozen large 2: 4, frozen small 3: 3, hot small 3: 5). The same line stands in claude/prod-worldgen-home ab13c99e. Only tests and tools/dump_region_plan.gd use the validator, no journey is refused by it. It wants the bars of test_region_lands.
- **frozen medium seed 1: 3 points in the water** ("3 places, no town, road, site or house in the water (3)"): of hamlets, sites, road points and houses together three lie too near the edge or in it; the row does not say which.

**The plants mountain and puddle are caught by their own rows, three each** (mountain: "past the pages there is no land in it" and the water's level in the south; puddle: "strand to land on, water to swim in, to sail on"). **plant=dry too** ("the river runs into it", 99 m aside, in all three worlds). The three points in the water of frozen medium seed 1 and the validator's bar show in every run beside them.

0 pass, 10 not; SCRIPT ERROR lines 4; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_great_water_REPAIRED_COPY_plant_dry | **red** | 97 | 1.9 | 3 |
| test_great_water_REPAIRED_COPY_plant_mountain | **red** | 94 | 2.0 | 3 |
| test_great_water_REPAIRED_COPY_plant_puddle | **red** | 94 | 1.9 | 3 |
| test_great_water_REPAIRED_COPY_seeds_3 | **red** | 264 | 2.0 | 2 |
| test_great_water_seeds_1_plant_dry | **red** | 2 | 0 | 3 |
| test_great_water_seeds_1_plant_mountain | **red** | 2 | 0 | 3 |
| test_great_water_seeds_1_plant_puddle | **red** | 2 | 0 | 3 |
| test_great_water_seeds_3 | **red** | 2 | 0 | 3 |
| test_region_plan | **red** | 74 | 1.9 | 3 |
| test_region_plan.run2 | **red** | 75 | 1.9 | 2 |

test_great_water_REPAIRED_COPY_plant_dry:
```
FAIL frozen medium seed 1: the river runs into it, level with it (99.0 m aside, 0.25 over it 60 m before)
FAIL frozen medium seed 1: 3 places, no town, road, site or house in the water (3)
FAIL frozen medium seed 1: the plan is sound ["biomes: 4 biomes, an automatic count wants at least 6"]
FAIL temperate medium seed 1: the river runs into it, level with it (99.0 m aside, 0.25 over it 60 m before)
FAIL hot medium seed 1: the river runs into it, level with it (99.0 m aside, 0.25 over it 60 m before)
SUMMARY 5 FAILED
```

test_great_water_REPAIRED_COPY_plant_mountain:
```
FAIL frozen medium seed 1: 26% of the south is water, everywhere over its bed (105 places not) and at one level (0 not)
FAIL frozen medium seed 1: past the pages there is no land in it (43.1 m over the water)
FAIL frozen medium seed 1: 3 places, no town, road, site or house in the water (3)
FAIL frozen medium seed 1: the plan is sound ["biomes: 4 biomes, an automatic count wants at least 6"]
FAIL temperate medium seed 1: 24% of the south is water, everywhere over its bed (84 places not) and at one level (0 not)
FAIL temperate medium seed 1: past the pages there is no land in it (43.1 m over the water)
FAIL hot medium seed 1: 24% of the south is water, everywhere over its bed (84 places not) and at one level (0 not)
FAIL hot medium seed 1: past the pages there is no land in it (43.1 m over the water)
SUMMARY 8 FAILED
```

test_great_water_REPAIRED_COPY_plant_puddle:
```
FAIL frozen medium seed 1: strand to land on (92), water to swim in near it (0), to sail on further out (0)
FAIL frozen medium seed 1: 3 places, no town, road, site or house in the water (3)
FAIL frozen medium seed 1: the plan is sound ["biomes: 4 biomes, an automatic count wants at least 6"]
FAIL temperate medium seed 1: strand to land on (145), water to swim in near it (0), to sail on further out (0)
FAIL hot medium seed 1: strand to land on (145), water to swim in near it (0), to sail on further out (0)
SUMMARY 5 FAILED
```

test_great_water_REPAIRED_COPY_seeds_3:
```
FAIL frozen medium seed 1: 3 places, no town, road, site or house in the water (3)
FAIL frozen medium seed 1: the plan is sound ["biomes: 4 biomes, an automatic count wants at least 6"]
FAIL frozen large seed 2: the plan is sound ["biomes: 4 biomes, an automatic count wants at least 6"]
FAIL frozen small seed 3: the plan is sound ["biomes: 3 biomes, an automatic count wants at least 6"]
FAIL hot small seed 3: the plan is sound ["biomes: 5 biomes, an automatic count wants at least 6"]
SUMMARY 5 FAILED
```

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

test_region_plan.run2:
```
  [FAIL] [RGN-D3] golden digest seed1_default (Linux-measured) -- expected 0b16e02d83d4bcc0e6c169ef22365fd51783602ffd5577e1ddd4592f2bd0adef got 4f2aa7c4593fce190a96bc68aeb978c18ffcfbf0ef6875167d0659c2db99f59b
  [FAIL] [RGN-D3] golden digest seed7_default (Linux-measured) -- expected 101ba0990fd39ec33041838590467d382d80f7e243f99a96d839f99005a33b0e got d69af30532b482c2f9d55ea9bacdddaf3f6feabb900f67791e09f69fc351dd84
  [FAIL] [RGN-D3] golden digest seed424242_tiny_cold (Linux-measured) -- expected 11388b112afe50820efcb299062e47679d7fcdc1e4e248ffaaeef47c967276df got 064d8ca06cab05f232e9a6579b6e726a9204a61671012147d4c8c659ae5692bd
```
