# Result 1231_204009_worldgen-whole4-p4_gt3 (FINAL, 21:12 UTC, by GT3)
- branch: claude/prod-worldgen-five-try22-p4 @ 2a7903037; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**test_every_script_loads goes red for one file only, the tool zz_dbg9.gd** (line 16, `RegionPlan` has no class name: `const RegionPlan := preload("res://world/region/region_plan.gd")` mends it, tried in RES_1231_203444_worldgen-look3-p4_gt3). Of 3761 scripts every other one loads, and nothing of the game uses that file: **the parts under THEN may run.** GT3 takes these too, as small jobs beside others (since 20:53 UTC); whoever has an empty box may take any of them, please name it.

**Plans on `claude/cloud-gt3-plans`, docs/cloud/gate/files/: plans_1231_204009_a.tar.gz (old_empire:1:5), _b (free_cities:3:5).**

**test_towns_whole, old_empire 1 to 4: PASS, no row red.** Both faults of 1231_193211 are cured: the hole in Ulormund, and the straight gate of Caelawyn.

3 pass, 3 not; SCRIPT ERROR lines 1; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_every_script_loads | **red** | 119 | 3.0 | 1 |
| test_towns_whole_only_free_cities_1_free_cities_2_free_cities_3_free_cities_4 | **red** | 439 | 3.4 | 1 |
| test_towns_whole_only_frontier_colonies_1_frontier_colonies_2_frontier_colonies_3_frontier_colonies_4 | **red** | 380 | 3.4 | 2 |
| test_towns_whole_only_old_empire_1_old_empire_2_old_empire_3_old_empire_4 | PASS | 340 | 3.4 | 2 |
| zz_plan_dump.free_cities_3_5 | PASS | 127 | 3.2 | 1 |
| zz_plan_dump.old_empire_1_5 | PASS | 99 | 3.2 | 1 |

test_every_script_loads:
```
SCRIPT ERROR: Parse Error: Identifier "RegionPlan" not declared in the current scope.
FAIL ES0 3761 scripts load  [res://world/settlement/tools/zz_dbg9.gd]
```

test_towns_whole_only_free_cities_1_free_cities_2_free_cities_3_free_cities_4:
```
FAIL TW1 nothing askew, open or loose: 2 faults  [free_cities:4 wall hamlet_5: a gap of 7.5 m at (-457, -2639); free_cities:4 wall hamlet_5: a gap of 7.4 m at (-469, -2648)]
FAIL TW11 no scraps of the old wall: 1 faults  [free_cities:1 Wilowyn: a tower of the old wall alone at (-8.690686, -1556.461)]
FAIL TW13 one gate before a fork: 1 faults  [free_cities:4 Pellaven: two gates 18 m apart at (-416.9, -2930.0) for two roads that part inside]
FAIL P9 planted: a scrap of an old wall is named
FAIL P8 planted: a hole in a yard is named
test_towns_whole: FAIL (5)
```

test_towns_whole_only_frontier_colonies_1_frontier_colonies_2_frontier_colonies_3_frontier_colonies_4:
```
FAIL TW1 nothing askew, open or loose: 1 faults  [frontier_colonies:3 hamlet_4 square: 5 stalls, 6 are the least for a town]
FAIL TW8 yards whole, quays with crane and jetty: 1 faults  [frontier_colonies:1 Fenothas: the landing has no jetty]
test_towns_whole: FAIL (2)
```
