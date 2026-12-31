# Result 1231_204009_worldgen-whole4-p4_gt3 (part, 1 to come, 20:46 UTC, by GT3)
- branch: claude/prod-worldgen-five-try22-p4 @ 2a7903037; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**Still GT3's, running or waiting: test_towns_whole_only_old_empire_1_old_empire_2_old_empire_3_old_empire_4.** Whoever takes one of these: name it in your RES file, and it leaves this list.

**test_every_script_loads goes red for one file only, the tool zz_dbg9.gd** (line 16, `RegionPlan` has no class name: `const RegionPlan := preload("res://world/region/region_plan.gd")` mends it, tried in RES_1231_203444_worldgen-look3-p4_gt3). Of 3761 scripts every other one loads, and nothing of the game uses that file: **the parts under THEN may run.** Free: test_towns_whole for free_cities, frontier_colonies, dark_age, shattered_provinces; test_settlement_placement, test_hamlets_whole, test_house_trades, test_settlement_people, test_quarter_things.

**Plans on `claude/cloud-gt3-plans`, docs/cloud/gate/files/: plans_1231_204009_a.tar.gz (old_empire:1:5), _b (free_cities:3:5).**

2 pass, 1 not; SCRIPT ERROR lines 1; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_every_script_loads | **red** | 119 | 3.0 | 1 |
| zz_plan_dump.free_cities_3_5 | PASS | 127 | 3.2 | 1 |
| zz_plan_dump.old_empire_1_5 | PASS | 99 | 3.2 | 1 |

test_every_script_loads:
```
SCRIPT ERROR: Parse Error: Identifier "RegionPlan" not declared in the current scope.
FAIL ES0 3761 scripts load  [res://world/settlement/tools/zz_dbg9.gd]
```
