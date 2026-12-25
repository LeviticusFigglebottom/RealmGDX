# Result 1225_110636_dungeons_gt8 (part, 4 to come, 11:33 UTC, by GT8)
- branch: claude/prod-mouths-ten@a2b317d6; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | verdict | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|---|
| test_db_mouths | PASS | 0 | 207 | 0 | 0 |
| test_every_script_loads | **FAIL** | 1 | 127 | 2 | 0 |
| test_mouth_pads | **FAIL** | 1 | 1 | 2 | 0 |

**test_db_mouths** (rc=0, 207 s)
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org

  [PASS] MO1 the table has every entrance, size, tier and variant (34 ids)
  [PASS] MO1 and is of today's pieces, whatever land and people they stand among (else run tools/bake_mouths.gd)
  [PASS] F1 planted: a row one voxel out is caught
  [PASS] MO2 48 mouths know what lies below them
  [PASS] F2 planted: a mouth of another kind than its dungeon is caught
  [PASS] MO3 48 mouths, each with the piece of its own place
  [PASS] MO4 48 ways in are walked from the mouth to the foot of the stair
  [PASS] F3 planted: land left uncut over a stair is caught
  [PASS] F4 planted: a stair with its floor out is caught
  [PASS] MO5 the prompt is at the mouth and at the foot of the stair, not on the road
  [PASS] MO6 9 states of a place, each seen at its mouth
  [PASS] F6 planted: a crate in the way in, and a thing nobody has drawn, are caught
  [PASS] MO6 they change with the place, and are taken down when he is far -- [0, 2, 4, 4], wanted [0, 2, 4, 4], left 0
SUMMARY: 13/13 PASS, 0 FAIL
```

**test_every_script_loads** (rc=1, 127 s)
```
SCRIPT ERROR: Parse Error: Identifier "RegionPlanInputs" not declared in the current scope.
SCRIPT ERROR: Parse Error: Identifier "RegionPlanner" not declared in the current scope.
FAIL ES0 3346 scripts load  [res://world/region/tests/test_mouth_pads.gd]
```

**test_mouth_pads** (rc=1, 1 s)
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org

SCRIPT ERROR: Parse Error: Identifier "RegionPlanInputs" not declared in the current scope.
          at: GDScript::reload (res://world/region/tests/test_mouth_pads.gd:37)
SCRIPT ERROR: Parse Error: Identifier "RegionPlanner" not declared in the current scope.
          at: GDScript::reload (res://world/region/tests/test_mouth_pads.gd:37)
ERROR: Failed to load script "res://world/region/tests/test_mouth_pads.gd" with error "Parse error".
   at: load (modules/gdscript/gdscript_resource_format.cpp:50)
```

**Taken by GT8, 11:24 UTC: test_db_mouths, test_every_script_loads, test_mouth_pads, test_mouths_walked.** What is not named here is not mine.
GT6 had set the request free at 11:16 UTC. test_mouth_pads runs with SEEDS=1,2,3; test_mouths_walked three times: SEED=2 REALM_COUNTRY=3, SEED=3 REALM_COUNTRY=3, SEED=2 REALM_COUNTRY=2. All their lines are printed below.

**test_mouth_pads does not parse, and test_every_script_loads is red for that alone:** line 37 names RegionPlanner and RegionPlanInputs, which are no global classes. test_region_plan.gd shows the way; the two lines wanted at the head:
```
const RegionPlanInputs := preload("res://world/region/region_plan_inputs.gd")
const RegionPlanner := preload("res://world/region/region_planner.gd")
```
REPAIRED_COPY_test_mouth_pads is the same test with these two lines, kept local, SEEDS=1,2,3.

