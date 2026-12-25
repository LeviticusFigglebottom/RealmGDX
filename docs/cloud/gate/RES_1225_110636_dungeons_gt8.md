# Result 1225_110636_dungeons_gt8 (final, 11:47 UTC, by GT8)
- branch: claude/prod-mouths-ten@a2b317d6; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | verdict | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|---|
| test_db_mouths | PASS | 0 | 207 | 0 | 0 |
| test_every_script_loads | **FAIL** | 1 | 127 | 2 | 0 |
| test_mouth_pads | **FAIL** | 1 | 1 | 2 | 0 |
| test_mouths_walked_SEED_3_COUNTRY_3 | **FAIL** | 1 | 323 | 0 | 1 |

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

**test_mouths_walked_SEED_3_COUNTRY_3** (rc=1, 323 s)
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org

WARNING: roadside: no verge for the fingerpost at junction_14
     at: push_warning (core/variant/variant_utility.cpp:1034)
     GDScript backtrace (most recent call first):
         [0] _signposts (res://world/roadside/region_roadside.gd:644)
         [1] setup (res://world/roadside/region_roadside.gd:68)
         [2] prepare (res://world/region/region_pager.gd:361)
         [3] build_valley (res://scenes/valley/valley_world.gd:357)
         [4] _ready (res://scenes/valley/living_valley.gd:636)
         [5] _run (res://world/region/tests/test_mouths_walked.gd:121)
region settlement hamlet_1 "Ulormund" at (-380, 500): grain, green round green, 62 buildings, clanfolk, temperate_meadow
region settlement hamlet_2 "Zanodor" at (480, 520): cloth, street round fold, 73 buildings, clanfolk, birch_hills
region settlement hamlet_3 "Eliford" at (80, -580): timber, street round timber_yard, 8 buildings, clanfolk, pine_upland
--- seed 3, the country of number 3, 12 mouths
ValleyWorld arrival: Actor1001 held at (-838.50, 43.91, 220.00) until the ground there is live
ValleyWorld arrival: Actor1001 set down at (-838.50, 43.91, 220.00) after 2.7 s
     barrow entrance_site_1: PROMPT at the foot of the way the key picks 'nothing'; longest held up 0.05 s
ValleyWorld arrival: Actor1001 held at (-900.00, 77.15, -401.50) until the ground there is live
ValleyWorld arrival: Actor1001 set down at (-900.00, 77.15, -401.50) after 0.9 s
     abandoned_mine entrance_site_2: PROMPT at the foot of the way the key picks 'nothing'; longest held up 0.05 s
ValleyWorld arrival: Actor1001 held at (855.00, 45.36, 341.50) until the ground there is live
ValleyWorld arrival: Actor1001 set down at (855.00, 45.36, 341.50) after 2.0 s
     cave_mouth entrance_site_3: PROMPT at the foot of the way the key picks 'nothing'; longest held up 0.05 s
ValleyWorld arrival: Actor1001 held at (341.36, 42.71, -539.36) until the ground there is live
ValleyWorld arrival: Actor1001 set down at (341.36, 42.71, -539.36) after 0.9 s
     sinkhole entrance_site_4: PROMPT at the foot of the way the key picks 'nothing'; longest held up 0.05 s
ValleyWorld arrival: Actor1001 held at (881.19, 31.65, 636.39) until the ground there is live
ValleyWorld arrival: Actor1001 set down at (881.19, 31.65, 636.39) after 0.8 s
     ice_cave entrance_site_5: PROMPT at the foot of the way the key picks 'nothing'; longest held up 0.05 s
ValleyWorld arrival: Actor1001 held at (-540.00, 19.42, 741.50) until the ground there is live
ValleyWorld arrival: Actor1001 set down at (-540.00, 19.42, 741.50) after 1.2 s
     ruined_tower entrance_site_6: PROMPT at the foot of the way the key picks 'nothing'; longest held up 0.08 s
ValleyWorld arrival: Actor1001 held at (298.50, 38.35, -880.00) until the ground there is live
ValleyWorld arrival: Actor1001 set down at (298.50, 38.35, -880.00) after 2.0 s
     crypt entrance_site_7: PROMPT at the foot of the way the key picks 'nothing'; longest held up 0.05 s
ValleyWorld arrival: Actor1001 held at (658.50, 52.40, -140.00) until the ground there is live
ValleyWorld arrival: Actor1001 set down at (658.50, 52.40, -140.00) after 0.9 s
     monster_lair entrance_site_8: in: 2.23 m short of point 3 of 3, at (653.23, 51.49, -140.17); longest held up 3.02 s at (653.23, 51.49, -140.17)
ValleyWorld arrival: Actor1001 held at (-138.60, 2.90, 819.47) until the ground there is live
ValleyWorld arrival: Actor1001 set down at (-138.60, 2.90, 819.47) after 2.7 s
     sinkhole entrance_site_9: PROMPT at the foot of the way the key picks 'nothing'; longest held up 0.07 s
ValleyWorld arrival: Actor1001 held at (-758.60, 33.40, 540.53) until the ground there is live
ValleyWorld arrival: Actor1001 set down at (-758.60, 33.40, 540.53) after 0.4 s
     sinkhole entrance_site_10: PROMPT at the foot of the way the key picks 'nothing'; longest held up 0.05 s
ValleyWorld arrival: Actor1001 held at (-378.78, 31.11, -376.35) until the ground there is live
ValleyWorld arrival: Actor1001 set down at (-378.78, 31.11, -376.35) after 1.9 s
     cave_mouth entrance_site_11: PROMPT at the foot of the way the key picks 'nothing'; longest held up 0.05 s
ValleyWorld arrival: Actor1001 held at (856.74, 74.90, -355.02) until the ground there is live
ValleyWorld arrival: Actor1001 set down at (856.74, 74.90, -355.02) after 2.8 s
     abandoned_mine entrance_site_12: in: 1.54 m short of point 2 of 5, at (852.92, 76.05, -356.44); longest held up 3.02 s at (852.92, 76.05, -356.44)
FAIL W1 10 of 12 mouths walked in and out by the forward key: barrow entrance_site_1: PROMPT at the foot of the way the key picks 'nothing' | abandoned_mine entrance_site_2: PROMPT at the foot of the way the key picks 'nothing' | cave_mouth entrance_site_3: PROMPT at the foot of the way the key picks 'nothing' | sinkhole entrance_site_4: PROMPT at the foot of the way the key picks 'nothing' | ice_cave entrance_site_5: PROMPT at the foot of the way the key picks 'nothing' | ruined_tower entrance_site_6: PROMPT at the foot of the way the key picks 'nothing' | crypt entrance_site_7: PROMPT at the foot of the way the key picks 'nothing' | monster_lair entrance_site_8: in: 2.23 m short of point 3 of 3, at (653.23, 51.49, -140.17) | sinkhole entrance_site_9: PROMPT at the foot of the way the key picks 'nothing' | sinkhole entrance_site_10: PROMPT at the foot of the way the key picks 'nothing' | cave_mouth entrance_site_11: PROMPT at the foot of the way the key picks 'nothing' | abandoned_mine entrance_site_12: in: 1.54 m short of point 2 of 5, at (852.92, 76.05, -356.44)
FAIL W1 never held up more than 3.02 s
FAIL W2 at the foot of 0 of 12 the key picks the mouth
ok   W3 the plant: a wall across the way is told
MOUTHS WALKED: FAILED (4 checks, 3 failed)
WARNING: 1415 ObjectDB instances were leaked at exit (run with `--verbose` for details).
   at: cleanup (core/object/object.cpp:2609)
```

**Taken by GT8, 11:24 UTC: test_db_mouths, test_every_script_loads, test_mouth_pads, test_mouths_walked.** What is not named here is not mine.
GT6 had set the request free at 11:16 UTC. test_mouth_pads runs with SEEDS=1,2,3; test_mouths_walked three times: SEED=2 REALM_COUNTRY=3, SEED=3 REALM_COUNTRY=3, SEED=2 REALM_COUNTRY=2. All their lines are printed below.

**test_mouth_pads does not parse, and test_every_script_loads is red for that alone:** line 37 names RegionPlanner and RegionPlanInputs, which are no global classes. test_region_plan.gd shows the way; the two lines wanted at the head:
```
const RegionPlanInputs := preload("res://world/region/region_plan_inputs.gd")
const RegionPlanner := preload("res://world/region/region_planner.gd")
```
With them it ran on to line 134 and stopped there with a second SCRIPT ERROR: `st["mouth"]`, a site of kind "entrance" that has no "mouth".

**test_mouths_walked SEED=3 REALM_COUNTRY=3, a finding in the game or in the plan, not in the walking: at the foot of 0 of 12 mouths the key picks the mouth.** `interact_target()` is empty there ("nothing") at all ten he reaches; he walks in without being held up. Two he does not reach: monster_lair entrance_site_8 (held 3.02 s at (653.23, 51.49, -140.17), 2.23 m short of point 3 of 3) and abandoned_mine entrance_site_12 (held 3.02 s at (852.92, 76.05, -356.44), 1.54 m short of point 2 of 5). living_valley.gd offers a mouth from SettlementEntrances.nearest and its `mouth["mouth"]`; that some entrances have no "mouth" in the plan may be the same thing (not traced).

**Closed: 1af306a7 (1225_114336) is the newer commit;** the walk with SEED=2 did not end here and runs there, with SEED=3 beside it (RES_1225_114336_dungeons_gt8).

