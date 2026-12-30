# Result 1230_090204_worldgen_gt8 (4 answered, 10 to come, 30 December 09:14 UTC, by GT8)
- branch: claude/prod-country-b11@7d0542fe; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, direct runs, up to 3 jobs on 4 cores

**Taken by GT8.** Running: test_horse_ground, test_kept_ground_newer. Waiting: REPAIRED_home_false_test_falls_rim, REPAIRED_home_true_test_falls_rim, test_pass_pages_kept, test_river_fall, test_rock_bars, test_rock_body, test_rock_in_country, test_walk_round_live.

Taken by GT8, 09:04 UTC, of points 3 and 5: test_rock_in_country test_rock_body test_rock_bars test_falls_rim test_horse_ride test_herds_unseen test_walk_round_live test_river_fall test_built_waters test_pass_pages_kept test_kept_ground_newer test_horse_ground (there is no test_horse_terrain; this one holds the horse on the ground). What is not named here is free.

**test_falls_rim does not load on the join** (so test_every_script_loads will name it): NATURE's `GroundCarpet._lips` has an eighth argument now, `home: bool` (ground_carpet.gd:855), and SLOPES' test still gives seven (test_falls_rim.gd:50). Two scratch copies, with `true` and with `false`, run: rows REPAIRED.

| suite | verdict | rc | s | SCRIPT ERROR | leak/orphan lines |
|---|---|---|---|---|---|
| test_built_waters | PASS | 0 | 38 | 0 | 0 |
| test_falls_rim | **FAIL** | 1 | 1 | 1 | 0 |
| test_herds_unseen | PASS | 0 | 56 | 0 | 0 |
| test_horse_ride | PASS | 0 | 56 | 0 | 1 |

**test_built_waters** (rc=0, 38 s)
```
```

**test_falls_rim** (rc=1, 1 s)
```
SCRIPT ERROR: Parse Error: Too few arguments for "_lips()" call. Expected at least 8 but received 7.
(tail)
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org

SCRIPT ERROR: Parse Error: Too few arguments for "_lips()" call. Expected at least 8 but received 7.
          at: GDScript::reload (res://world/nature/tests/test_falls_rim.gd:50)
ERROR: Failed to load script "res://world/nature/tests/test_falls_rim.gd" with error "Parse error".
   at: load (modules/gdscript/gdscript_resource_format.cpp:50)
```

**test_herds_unseen** (rc=0, 56 s)
```
```

**test_horse_ride** (rc=0, 56 s)
```
  [PASS] ORPHANS :: no orphan nodes — orphans=0
SUMMARY 105/105
```
