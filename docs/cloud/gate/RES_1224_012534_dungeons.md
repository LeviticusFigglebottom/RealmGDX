# Result 1224_012534_dungeons (final, 01:44 UTC, by GT8)
- branch: claude/prod-ladders@4d40e5dd; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|
| lambda_lint | 0 | 7 | 0 | 0 |
| op_lint | 0 | 157 | 0 | 0 |
| test_barrow_keeps_him | 0 | 606 | 0 | 1 |
| test_barrow_mouth | 0 | 221 | 0 | 1 |
| test_ladder_in_play | 0 | 122 | 0 | 1 |
| test_saddle_fight | 0 | 28 | 0 | 0 |
| test_site_ladders | 0 | 122 | 0 | 0 |
| test_swim_and_needs | 0 | 3 | 0 | 0 |
| test_swim_pose | 0 | 82 | 0 | 0 |
| test_valley_saddle | 0 | 277 | 0 | 2 |
| test_valley_site_dungeon_mount | 0 | 178 | 0 | 3 |

**lambda_lint** (rc=0, 7 s)
```
6 passed in 3.84s
```

**op_lint** (rc=0, 157 s)
```
78 passed in 43.77s
```

**test_barrow_keeps_him** (rc=0, 606 s)
```
SUMMARY: 4/4 PASS, 0 FAIL
```

**test_barrow_mouth** (rc=0, 221 s)
```
SUMMARY test_barrow_mouth: 5 passed, 0 failed
```

**test_ladder_in_play** (rc=0, 122 s)
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org

region settlement hamlet_1 "Fenunmere" at (-320, -520): timber, green round timber_yard, 8 buildings, fenfolk, mixed_forest
region settlement hamlet_2 "Evilmund" at (640, -260): grain, street round green, 20 buildings, clanfolk, birch_hills
region settlement hamlet_3 "Belofell" at (100, -720): fish, cross round well_square, 20 buildings, clanfolk, mixed_forest
  [PASS] LP0 a level with a ladder down stands, 2.75 m of it
  [PASS] LP1 takes it true, at the foot true (2.41 m down), the key leads to level 1, put back 0 times
  [PASS] LP2 up and out again true, put back 0 times
WARNING: Actor1001 fell under the level at (8196.44, -0.25, 493.84); back on firm ground at (8196.03, 1.53, 493.84)
     at: push_warning (core/variant/variant_utility.cpp:1034)
     GDScript backtrace (most recent call first):
         [0] _keep_in_level (res://scenes/valley/valley_world.gd:1686)
         [1] _physics_process (res://scenes/valley/valley_world.gd:1708)
  [PASS] LP3 let go half way: caught 1 times, on firm ground true
SUMMARY: 4/4 PASS, 0 FAIL
WARNING: 122 ObjectDB instances were leaked at exit (run with `--verbose` for details).
   at: cleanup (core/object/object.cpp:2609)
```

**test_saddle_fight** (rc=0, 28 s)
```
```

**test_site_ladders** (rc=0, 122 s)
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org

  [PASS] LA1 12 ladders; []
   he stands at (2.752, 0.0, -0.900391) of the ladder (up, aside, out), on the floor: true, high 2.75, top_out true
   after walking at it: (2.752, 0.0, -0.729492), move_dir (1.0, 0.0, 0.0); state 0, down false, yielded false, the ladder known true seen true
  [PASS] LA2 level 0: takes it true, reaches its end true, the key there leads to level 1, and out again true
   he stands at (0.000195, 0.0, 1.700012) of the ladder (up, aside, out), on the floor: true, high 5.62, top_out false
   after walking at it: (0.009482, 0.128906, 0.792145), move_dir (-0.059244, 0.0, -0.998244); state 0, down false, yielded false, the ladder known true seen true
  [PASS] LA3 level 1: takes it true, reaches its end true, the key there leads to level 0
  [PASS] LA4 dropped a metre before it he stands at (0.000195, 0.0, 1.0) (up, aside, out), stays there true, takes it after true
   he stands at (2.750196, 0.0, -0.900024) of the ladder (up, aside, out), on the floor: true, high 2.75, top_out true
   after walking at it: (2.750196, -0.00293, -0.434326), move_dir (0.000379, 0.0, 1.0); state 0, down false, yielded false, the ladder known true seen true
  [PASS] LA5 level 1: takes it true, reaches its end true, the key there leads to level 0, and out again true
   he stands at (0.000195, 0.0, 1.700195) of the ladder (up, aside, out), on the floor: true, high 5.62, top_out false
   after walking at it: (0.008762, 0.219666, 0.756836), move_dir (-0.995156, 0.0, 0.09831); state 0, down false, yielded false, the ladder known true seen true
  [PASS] LA6 level 0: takes it true, reaches its end true, the key there leads to level 1
SUMMARY test_site_ladders: 6 passed, 0 failed
```

**test_swim_and_needs** (rc=0, 3 s)
```
SWIM_AND_NEEDS_TESTS: passed=36 failed=0 digest=c3a61e48e49d631683963f422d8370ce6caad79fe066249aec8ca166b03c5762
```

**test_swim_pose** (rc=0, 82 s)
```
```

**test_valley_saddle** (rc=0, 277 s)
```
VALLEY_SADDLE_SUMMARY: passed=55 failed=0
```

**test_valley_site_dungeon_mount** (rc=0, 178 s)
```
SUMMARY: 23/23 PASS, 0 FAIL
```

op_lint and lambda_lint: their own tests, then the check, as the gates of data_tools_ci.sh have them.

