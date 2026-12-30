# Result 1230_090204_worldgen_gt8 (final, 30 December 09:38 UTC, by GT8)
- branch: claude/prod-country-b11@7d0542fe; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, direct runs, up to 3 jobs on 4 cores

Taken by GT8, 09:04 UTC, of points 3 and 5: test_rock_in_country test_rock_body test_rock_bars test_falls_rim test_horse_ride test_herds_unseen test_walk_round_live test_river_fall test_built_waters test_pass_pages_kept test_kept_ground_newer test_horse_ground (there is no test_horse_terrain; this one holds the horse on the ground). What is not named here is free.

**test_falls_rim does not load on the join** (so test_every_script_loads will name it): NATURE's `GroundCarpet._lips` has an eighth argument now, `home: bool` (ground_carpet.gd:855), and SLOPES' test still gives seven (test_falls_rim.gd:50). Two scratch copies, with `true` and with `false` (rows REPAIRED), are both green, FR1 to FR3: the mend is the one argument, `true`, since the falls lie in Belorgard.

**test_rock_bars: 11 of 12, one PLANT does not bite.** RW9, "60 m of road under rock: 0 places of it in rock, a cart's box meets rock 0 times" is right for the game; the planted fault (the road laid aside) also finds 0 and 0, so the row cannot see a fault on this road. The same red on a304b320, green on SLOPES' ba0d5da3 (both on the hub): the join's other roads give the plant no rock to meet. Every other row is green.

**All twelve are through:** ten green as they are, test_falls_rim green with one argument more, test_rock_bars as above.

| suite | verdict | rc | s | SCRIPT ERROR | leak/orphan lines |
|---|---|---|---|---|---|
| AGAIN_test_rock_bars | **FAIL** | 1 | 232 | 0 | 1 |
| REPAIRED_home_false_test_falls_rim | PASS | 0 | 122 | 0 | 0 |
| REPAIRED_home_true_test_falls_rim | PASS | 0 | 144 | 0 | 0 |
| test_built_waters | PASS | 0 | 38 | 0 | 0 |
| test_falls_rim | **FAIL** | 1 | 1 | 1 | 0 |
| test_herds_unseen | PASS | 0 | 56 | 0 | 0 |
| test_horse_ground | PASS | 0 | 161 | 0 | 1 |
| test_horse_ride | PASS | 0 | 56 | 0 | 1 |
| test_kept_ground_newer | PASS | 0 | 261 | 0 | 0 |
| test_pass_pages_kept | PASS | 0 | 278 | 0 | 0 |
| test_river_fall | PASS | 0 | 159 | 0 | 0 |
| test_rock_bars | **FAIL** | 1 | 218 | 0 | 1 |
| test_rock_body | PASS | 0 | 57 | 0 | 0 |
| test_rock_in_country | PASS | 0 | 238 | 0 | 1 |
| test_walk_round_live | PASS | 0 | 215 | 0 | 1 |

**AGAIN_test_rock_bars** (rc=1, 232 s)
```
FAIL RW9 60 m of road under rock: 0 places of it in rock, a cart's box meets rock 0 times; planted, aside: 0 places, 0 times
test_rock_bars: 1 FAILED
WARNING: 1 ObjectDB instance was leaked at exit (run with `--verbose` for details).
(tail)
the road at (362.9792, 643.3333), the side beside it rises 4.5 m in eight
FAIL RW9 60 m of road under rock: 0 places of it in rock, a cart's box meets rock 0 times; planted, aside: 0 places, 0 times
ok   RW9 a man on foot came 56 of 56 m along it
test_rock_bars: 1 FAILED
WARNING: 1 ObjectDB instance was leaked at exit (run with `--verbose` for details).
   at: cleanup (core/object/object.cpp:2609)
```

**REPAIRED_home_false_test_falls_rim** (rc=0, 122 s)
```
```

**REPAIRED_home_true_test_falls_rim** (rc=0, 144 s)
```
```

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

**test_horse_ground** (rc=0, 161 s)
```
WARNING: 2 ObjectDB instances were leaked at exit (run with `--verbose` for details).
```

**test_horse_ride** (rc=0, 56 s)
```
  [PASS] ORPHANS :: no orphan nodes — orphans=0
SUMMARY 105/105
```

**test_kept_ground_newer** (rc=0, 261 s)
```
SUMMARY PASS
```

**test_pass_pages_kept** (rc=0, 278 s)
```
```

**test_river_fall** (rc=0, 159 s)
```
SUMMARY test_river_fall: 16 checks, 0 failed
```

**test_rock_bars** (rc=1, 218 s)
```
FAIL RW9 60 m of road under rock: 0 places of it in rock, a cart's box meets rock 0 times; planted, aside: 0 places, 0 times
test_rock_bars: 1 FAILED
WARNING: 2 ObjectDB instances were leaked at exit (run with `--verbose` for details).
(tail)
the road at (362.9792, 643.3333), the side beside it rises 4.5 m in eight
FAIL RW9 60 m of road under rock: 0 places of it in rock, a cart's box meets rock 0 times; planted, aside: 0 places, 0 times
ok   RW9 a man on foot came 56 of 56 m along it
test_rock_bars: 1 FAILED
WARNING: 2 ObjectDB instances were leaked at exit (run with `--verbose` for details).
   at: cleanup (core/object/object.cpp:2609)
```

**test_rock_body** (rc=0, 57 s)
```
```

**test_rock_in_country** (rc=0, 238 s)
```
WARNING: 2 ObjectDB instances were leaked at exit (run with `--verbose` for details).
```

**test_walk_round_live** (rc=0, 215 s)
```
== test_walk_round_live: 14 passed, 0 failed ==
WARNING: 11 ObjectDB instances were leaked at exit (run with `--verbose` for details).
```
