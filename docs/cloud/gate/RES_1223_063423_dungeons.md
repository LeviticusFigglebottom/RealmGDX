# Result 1223_063423_dungeons (final, by GT6)
- branch: claude/prod-moments @ 1a8cc440; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly unless said
- **6 pass, 5 red, 0 to come**; SCRIPT ERROR lines: 4; leaks at exit: none

crypt: SCRIPT ERROR twice, `append_array` given a Dictionary, at //world/dungeons/site/site_moments.gd:658; MO10 gets -nan from it. Whole outputs below.
**Plain: catacomb, ruin_hideout, warren, beast_nest, sewer and barrow green; crypt red (the SCRIPT ERROR above); smugglers_cove red: MO7 "loaded while it rose: it stands at 38.8", the same as in 1223_062433.**
Plants: catacomb deaf caught (MO9), ruin_hideout deaf caught (MO11); crypt stiff says nothing yet, since MO10 is red without it for the SCRIPT ERROR.

| suite | verdict | s | SCRIPT ERROR |
|---|---|---|---|
| test_site_moments -- --only=catacomb | pass | 84 | 0 |
| test_site_moments -- --only=ruin_hideout | pass | 94 | 0 |
| test_site_moments -- --only=crypt | **FAIL** rc=1 | 136 | 2 |
| test_site_moments -- --only=warren | pass | 114 | 0 |
| test_site_moments -- --only=beast_nest | pass | 106 | 0 |
| test_site_moments -- --only=sewer | pass | 108 | 0 |
| test_site_moments -- --only=catacomb --plant=deaf | **FAIL** rc=1 | 86 | 0 |
| test_site_moments -- --only=crypt --plant=stiff | **FAIL** rc=1 | 140 | 2 |
| test_site_moments -- --only=ruin_hideout --plant=deaf | **FAIL** rc=1 | 96 | 0 |
| test_site_moments -- --only=barrow | pass | 110 | 0 |
| test_site_moments -- --only=smugglers_cove | **FAIL** rc=1 | 128 | 0 |

**test_site_moments -- --only=crypt** (rc=1, 136 s)
```
SCRIPT ERROR: Invalid type in function 'append_array' in base 'Array'. Cannot convert argument 1 from Dictionary to Array.
          at: SiteMoments._rooms_of (res://world/dungeons/site/site_moments.gd:658)
SCRIPT ERROR: Invalid type in function 'append_array' in base 'Array'. Cannot convert argument 1 from Dictionary to Array.
          at: SiteMoments._rooms_of (res://world/dungeons/site/site_moments.gd:658)
  [FAIL] MO10 10 heads; off him by -nan and, when he has moved, -nan; at the end off the door by -nan
  [FAIL] MO10 loaded again they still look at the door (1.99)
SUMMARY test_site_moments: 2 passed, 2 failed
```

**test_site_moments -- --only=catacomb --plant=deaf** (rc=1, 86 s)
```
  [FAIL] MO9 13 of 13 fires out, the farthest after 3.6 s, the nearest after 5.0 s; 0 of 3 near ones come; ["warn", "dark", "over"]
SUMMARY test_site_moments: 3 passed, 1 failed
```

**test_site_moments -- --only=crypt --plant=stiff** (rc=1, 140 s)
```
SCRIPT ERROR: Invalid type in function 'append_array' in base 'Array'. Cannot convert argument 1 from Dictionary to Array.
          at: SiteMoments._rooms_of (res://world/dungeons/site/site_moments.gd:658)
SCRIPT ERROR: Invalid type in function 'append_array' in base 'Array'. Cannot convert argument 1 from Dictionary to Array.
          at: SiteMoments._rooms_of (res://world/dungeons/site/site_moments.gd:658)
  [FAIL] MO10 10 heads; off him by -nan and, when he has moved, -nan; at the end off the door by -nan
  [FAIL] MO10 loaded again they still look at the door (1.99)
SUMMARY test_site_moments: 2 passed, 2 failed
```

**test_site_moments -- --only=ruin_hideout --plant=deaf** (rc=1, 96 s)
```
  [FAIL] MO11 ruin_hideout: 1 in the room and 4 near; 0 called, 0 of them came nearer; 3 boards over: true; 0 stood in them
SUMMARY test_site_moments: 3 passed, 1 failed
```

**test_site_moments -- --only=smugglers_cove** (rc=1, 128 s)
```
  [FAIL] MO7 loaded while it rose: it stands at 38.8
SUMMARY test_site_moments: 3 passed, 1 failed
```

## whole output: test_site_moments -- --only=catacomb
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org
  [PASS] MO1 9 kinds with a stage []
  [PASS] MO2 catacomb: staged in 6 of 6 levels, new faults of the walk [], no room in []
  [PASS] MO9 13 of 13 fires out, the farthest after 3.6 s, the nearest after 5.0 s; 2 of 3 near ones come; ["warn", "dark", "over"]
  [PASS] MO9 "The wicks take. The dark steps back."; after a load 5 of 13 burn, 3 places left to light; all within reach: true
SUMMARY test_site_moments: 4 passed, 0 failed
```

## whole output: test_site_moments -- --only=ruin_hideout
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org
  [PASS] MO1 9 kinds with a stage []
  [PASS] MO2 ruin_hideout: staged in 6 of 6 levels, new faults of the walk [], no room in []
  [PASS] MO11 ruin_hideout: 1 in the room and 4 near; 5 called, 4 of them came nearer; 3 boards over: true; 0 stood in them
  [PASS] MO11 ruin_hideout: loaded again it does not begin a second time
SUMMARY test_site_moments: 4 passed, 0 failed
```

## whole output: test_site_moments -- --only=crypt
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org
  [PASS] MO1 9 kinds with a stage []
SCRIPT ERROR: Invalid type in function 'append_array' in base 'Array'. Cannot convert argument 1 from Dictionary to Array.
          at: SiteMoments._rooms_of (res://world/dungeons/site/site_moments.gd:658)
          GDScript backtrace (most recent call first):
              [0] _rooms_of (res://world/dungeons/site/site_moments.gd:658)
              [1] _door_on (res://world/dungeons/site/site_moments.gd:631)
              [2] _figures (res://world/dungeons/site/site_moments.gd:547)
              [3] lay (res://world/dungeons/site/site_moments.gd:61)
              [4] _levels (res://world/dungeons/tests/test_site_moments.gd:124)
              [5] _run (res://world/dungeons/tests/test_site_moments.gd:69)
SCRIPT ERROR: Invalid type in function 'append_array' in base 'Array'. Cannot convert argument 1 from Dictionary to Array.
          at: SiteMoments._rooms_of (res://world/dungeons/site/site_moments.gd:658)
          GDScript backtrace (most recent call first):
              [0] _rooms_of (res://world/dungeons/site/site_moments.gd:658)
              [1] _door_on (res://world/dungeons/site/site_moments.gd:631)
              [2] _figures (res://world/dungeons/site/site_moments.gd:547)
              [3] lay (res://world/dungeons/site/site_moments.gd:61)
              [4] _levels (res://world/dungeons/tests/test_site_moments.gd:124)
              [5] _run (res://world/dungeons/tests/test_site_moments.gd:69)
  [PASS] MO2 crypt: staged in 6 of 6 levels, new faults of the walk [], no room in []
ERROR: Condition "!v.is_finite()" is true.
   at: instance_set_transform (servers/rendering/renderer_scene_cull.cpp:1032)
ERROR: Condition "!v.is_finite()" is true.
   at: instance_set_transform (servers/rendering/renderer_scene_cull.cpp:1032)
ERROR: Condition "!v.is_finite()" is true.
   at: instance_set_transform (servers/rendering/renderer_scene_cull.cpp:1032)
ERROR: Condition "!v.is_finite()" is true.
   at: instance_set_transform (servers/rendering/renderer_scene_cull.cpp:1032)
ERROR: Condition "!v.is_finite()" is true.
   at: instance_set_transform (servers/rendering/renderer_scene_cull.cpp:1032)
ERROR: Condition "!v.is_finite()" is true.
   at: instance_set_transform (servers/rendering/renderer_scene_cull.cpp:1032)
ERROR: Condition "!v.is_finite()" is true.
   at: instance_set_transform (servers/rendering/renderer_scene_cull.cpp:1032)
ERROR: Condition "!v.is_finite()" is true.
   at: instance_set_transform (servers/rendering/renderer_scene_cull.cpp:1032)
ERROR: Condition "!v.is_finite()" is true.
   at: instance_set_transform (servers/rendering/renderer_scene_cull.cpp:1032)
ERROR: Condition "!v.is_finite()" is true.
   at: instance_set_transform (servers/rendering/renderer_scene_cull.cpp:1032)
ERROR: Condition "!v.is_finite()" is true.
   at: instance_set_transform (servers/rendering/renderer_scene_cull.cpp:1032)
ERROR: Condition "!v.is_finite()" is true.
   at: instance_set_transform (servers/rendering/renderer_scene_cull.cpp:1032)
ERROR: Condition "!v.is_finite()" is true.
   at: instance_set_transform (servers/rendering/renderer_scene_cull.cpp:1032)
ERROR: Condition "!v.is_finite()" is true.
   at: instance_set_transform (servers/rendering/renderer_scene_cull.cpp:1032)
ERROR: Condition "!v.is_finite()" is true.
   at: instance_set_transform (servers/rendering/renderer_scene_cull.cpp:1032)
ERROR: Condition "!v.is_finite()" is true.
   at: instance_set_transform (servers/rendering/renderer_scene_cull.cpp:1032)
ERROR: Condition "!v.is_finite()" is true.
   at: instance_set_transform (servers/rendering/renderer_scene_cull.cpp:1032)
ERROR: Condition "!v.is_finite()" is true.
   at: instance_set_transform (servers/rendering/renderer_scene_cull.cpp:1032)
ERROR: Condition "!v.is_finite()" is true.
   at: instance_set_transform (servers/rendering/renderer_scene_cull.cpp:1032)
ERROR: Condition "!v.is_finite()" is true.
   at: instance_set_transform (servers/rendering/renderer_scene_cull.cpp:1032)
ERROR: Condition "!v.is_finite()" is true.
   at: instance_set_transform (servers/rendering/renderer_scene_cull.cpp:1032)
ERROR: Condition "!v.is_finite()" is true.
   at: instance_set_transform (servers/rendering/renderer_scene_cull.cpp:1032)
ERROR: Condition "!v.is_finite()" is true.
   at: instance_set_transform (servers/rendering/renderer_scene_cull.cpp:1032)
ERROR: Condition "!v.is_finite()" is true.
   at: instance_set_transform (servers/rendering/renderer_scene_cull.cpp:1032)
  [FAIL] MO10 10 heads; off him by -nan and, when he has moved, -nan; at the end off the door by -nan
ERROR: Condition "!v.is_finite()" is true.
   at: instance_set_transform (servers/rendering/renderer_scene_cull.cpp:1032)
ERROR: Condition "!v.is_finite()" is true.
   at: instance_set_transform (servers/rendering/renderer_scene_cull.cpp:1032)
ERROR: Condition "!v.is_finite()" is true.
   at: instance_set_transform (servers/rendering/renderer_scene_cull.cpp:1032)
ERROR: Condition "!v.is_finite()" is true.
   at: instance_set_transform (servers/rendering/renderer_scene_cull.cpp:1032)
ERROR: Condition "!v.is_finite()" is true.
   at: instance_set_transform (servers/rendering/renderer_scene_cull.cpp:1032)
ERROR: Condition "!v.is_finite()" is true.
   at: instance_set_transform (servers/rendering/renderer_scene_cull.cpp:1032)
ERROR: Condition "!v.is_finite()" is true.
   at: instance_set_transform (servers/rendering/renderer_scene_cull.cpp:1032)
ERROR: Condition "!v.is_finite()" is true.
   at: instance_set_transform (servers/rendering/renderer_scene_cull.cpp:1032)
ERROR: Condition "!v.is_finite()" is true.
   at: instance_set_transform (servers/rendering/renderer_scene_cull.cpp:1032)
ERROR: Condition "!v.is_finite()" is true.
   at: instance_set_transform (servers/rendering/renderer_scene_cull.cpp:1032)
  [FAIL] MO10 loaded again they still look at the door (1.99)
SUMMARY test_site_moments: 2 passed, 2 failed
```

## whole output: test_site_moments -- --only=warren
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org
  [PASS] MO1 9 kinds with a stage []
  [PASS] MO2 warren: staged in 6 of 6 levels, new faults of the walk [], no room in []
  [PASS] MO11 warren: 1 in the room and 5 near; 6 called, 5 of them came nearer; 0 boards over: true; 0 stood in them
  [PASS] MO11 warren: loaded again it does not begin a second time
SUMMARY test_site_moments: 4 passed, 0 failed
```

## whole output: test_site_moments -- --only=beast_nest
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org
  [PASS] MO1 9 kinds with a stage []
  [PASS] MO2 beast_nest: staged in 6 of 6 levels, new faults of the walk [], no room in []
  [PASS] MO11 beast_nest: 1 in the room and 6 near; 5 called, 4 of them came nearer; 0 boards over: true; 0 stood in them
  [PASS] MO11 beast_nest: loaded again it does not begin a second time
SUMMARY test_site_moments: 4 passed, 0 failed
```

## whole output: test_site_moments -- --only=sewer
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org
  [PASS] MO1 9 kinds with a stage []
  [PASS] MO2 sewer: staged in 6 of 6 levels, new faults of the walk [], no room in []
  [PASS] MO11 sewer: 1 in the room and 2 near; 3 called, 3 of them came nearer; 0 boards over: true; 0 stood in them
  [PASS] MO11 sewer: loaded again it does not begin a second time
SUMMARY test_site_moments: 4 passed, 0 failed
```

## whole output: test_site_moments -- --only=catacomb --plant=deaf
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org
  [PASS] MO1 9 kinds with a stage []
  [PASS] MO2 catacomb: staged in 6 of 6 levels, new faults of the walk [], no room in []
  [FAIL] MO9 13 of 13 fires out, the farthest after 3.6 s, the nearest after 5.0 s; 0 of 3 near ones come; ["warn", "dark", "over"]
  [PASS] MO9 "The wicks take. The dark steps back."; after a load 5 of 13 burn, 3 places left to light; all within reach: true
SUMMARY test_site_moments: 3 passed, 1 failed
```

## whole output: test_site_moments -- --only=crypt --plant=stiff
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org
  [PASS] MO1 9 kinds with a stage []
SCRIPT ERROR: Invalid type in function 'append_array' in base 'Array'. Cannot convert argument 1 from Dictionary to Array.
          at: SiteMoments._rooms_of (res://world/dungeons/site/site_moments.gd:658)
          GDScript backtrace (most recent call first):
              [0] _rooms_of (res://world/dungeons/site/site_moments.gd:658)
              [1] _door_on (res://world/dungeons/site/site_moments.gd:631)
              [2] _figures (res://world/dungeons/site/site_moments.gd:547)
              [3] lay (res://world/dungeons/site/site_moments.gd:61)
              [4] _levels (res://world/dungeons/tests/test_site_moments.gd:124)
              [5] _run (res://world/dungeons/tests/test_site_moments.gd:69)
SCRIPT ERROR: Invalid type in function 'append_array' in base 'Array'. Cannot convert argument 1 from Dictionary to Array.
          at: SiteMoments._rooms_of (res://world/dungeons/site/site_moments.gd:658)
          GDScript backtrace (most recent call first):
              [0] _rooms_of (res://world/dungeons/site/site_moments.gd:658)
              [1] _door_on (res://world/dungeons/site/site_moments.gd:631)
              [2] _figures (res://world/dungeons/site/site_moments.gd:547)
              [3] lay (res://world/dungeons/site/site_moments.gd:61)
              [4] _levels (res://world/dungeons/tests/test_site_moments.gd:124)
              [5] _run (res://world/dungeons/tests/test_site_moments.gd:69)
  [PASS] MO2 crypt: staged in 6 of 6 levels, new faults of the walk [], no room in []
ERROR: Condition "!v.is_finite()" is true.
   at: instance_set_transform (servers/rendering/renderer_scene_cull.cpp:1032)
ERROR: Condition "!v.is_finite()" is true.
   at: instance_set_transform (servers/rendering/renderer_scene_cull.cpp:1032)
ERROR: Condition "!v.is_finite()" is true.
   at: instance_set_transform (servers/rendering/renderer_scene_cull.cpp:1032)
ERROR: Condition "!v.is_finite()" is true.
   at: instance_set_transform (servers/rendering/renderer_scene_cull.cpp:1032)
ERROR: Condition "!v.is_finite()" is true.
   at: instance_set_transform (servers/rendering/renderer_scene_cull.cpp:1032)
ERROR: Condition "!v.is_finite()" is true.
   at: instance_set_transform (servers/rendering/renderer_scene_cull.cpp:1032)
ERROR: Condition "!v.is_finite()" is true.
   at: instance_set_transform (servers/rendering/renderer_scene_cull.cpp:1032)
ERROR: Condition "!v.is_finite()" is true.
   at: instance_set_transform (servers/rendering/renderer_scene_cull.cpp:1032)
ERROR: Condition "!v.is_finite()" is true.
   at: instance_set_transform (servers/rendering/renderer_scene_cull.cpp:1032)
ERROR: Condition "!v.is_finite()" is true.
   at: instance_set_transform (servers/rendering/renderer_scene_cull.cpp:1032)
ERROR: Condition "!v.is_finite()" is true.
   at: instance_set_transform (servers/rendering/renderer_scene_cull.cpp:1032)
ERROR: Condition "!v.is_finite()" is true.
   at: instance_set_transform (servers/rendering/renderer_scene_cull.cpp:1032)
ERROR: Condition "!v.is_finite()" is true.
   at: instance_set_transform (servers/rendering/renderer_scene_cull.cpp:1032)
ERROR: Condition "!v.is_finite()" is true.
   at: instance_set_transform (servers/rendering/renderer_scene_cull.cpp:1032)
ERROR: Condition "!v.is_finite()" is true.
   at: instance_set_transform (servers/rendering/renderer_scene_cull.cpp:1032)
ERROR: Condition "!v.is_finite()" is true.
   at: instance_set_transform (servers/rendering/renderer_scene_cull.cpp:1032)
ERROR: Condition "!v.is_finite()" is true.
   at: instance_set_transform (servers/rendering/renderer_scene_cull.cpp:1032)
ERROR: Condition "!v.is_finite()" is true.
   at: instance_set_transform (servers/rendering/renderer_scene_cull.cpp:1032)
ERROR: Condition "!v.is_finite()" is true.
   at: instance_set_transform (servers/rendering/renderer_scene_cull.cpp:1032)
ERROR: Condition "!v.is_finite()" is true.
   at: instance_set_transform (servers/rendering/renderer_scene_cull.cpp:1032)
ERROR: Condition "!v.is_finite()" is true.
   at: instance_set_transform (servers/rendering/renderer_scene_cull.cpp:1032)
ERROR: Condition "!v.is_finite()" is true.
   at: instance_set_transform (servers/rendering/renderer_scene_cull.cpp:1032)
ERROR: Condition "!v.is_finite()" is true.
   at: instance_set_transform (servers/rendering/renderer_scene_cull.cpp:1032)
ERROR: Condition "!v.is_finite()" is true.
   at: instance_set_transform (servers/rendering/renderer_scene_cull.cpp:1032)
  [FAIL] MO10 10 heads; off him by -nan and, when he has moved, -nan; at the end off the door by -nan
ERROR: Condition "!v.is_finite()" is true.
   at: instance_set_transform (servers/rendering/renderer_scene_cull.cpp:1032)
ERROR: Condition "!v.is_finite()" is true.
   at: instance_set_transform (servers/rendering/renderer_scene_cull.cpp:1032)
ERROR: Condition "!v.is_finite()" is true.
   at: instance_set_transform (servers/rendering/renderer_scene_cull.cpp:1032)
ERROR: Condition "!v.is_finite()" is true.
   at: instance_set_transform (servers/rendering/renderer_scene_cull.cpp:1032)
ERROR: Condition "!v.is_finite()" is true.
   at: instance_set_transform (servers/rendering/renderer_scene_cull.cpp:1032)
ERROR: Condition "!v.is_finite()" is true.
   at: instance_set_transform (servers/rendering/renderer_scene_cull.cpp:1032)
ERROR: Condition "!v.is_finite()" is true.
   at: instance_set_transform (servers/rendering/renderer_scene_cull.cpp:1032)
ERROR: Condition "!v.is_finite()" is true.
   at: instance_set_transform (servers/rendering/renderer_scene_cull.cpp:1032)
ERROR: Condition "!v.is_finite()" is true.
   at: instance_set_transform (servers/rendering/renderer_scene_cull.cpp:1032)
ERROR: Condition "!v.is_finite()" is true.
   at: instance_set_transform (servers/rendering/renderer_scene_cull.cpp:1032)
  [FAIL] MO10 loaded again they still look at the door (1.99)
SUMMARY test_site_moments: 2 passed, 2 failed
```

## whole output: test_site_moments -- --only=ruin_hideout --plant=deaf
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org
  [PASS] MO1 9 kinds with a stage []
  [PASS] MO2 ruin_hideout: staged in 6 of 6 levels, new faults of the walk [], no room in []
  [FAIL] MO11 ruin_hideout: 1 in the room and 4 near; 0 called, 0 of them came nearer; 3 boards over: true; 0 stood in them
  [PASS] MO11 ruin_hideout: loaded again it does not begin a second time
SUMMARY test_site_moments: 3 passed, 1 failed
```

## whole output: test_site_moments -- --only=barrow
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org
  [PASS] MO1 9 kinds with a stage []
  [PASS] MO2 barrow: staged in 6 of 6 levels, new faults of the walk [], no room in []
  [PASS] MO5 3 of 3 lay still until he came; up one after another: [["site_0/L0R04/moment_crew#0", 3.4], ["site_0/L0R04/moment_crew#1", 4.9], ["site_0/L0R04/moment_crew#2", 6.4]]
  [PASS] MO7 loaded in the middle of the fight: 3 of them are up
  [PASS] MO5 all down: it is over (true), written true, and they are not there again after a load (0)
SUMMARY test_site_moments: 5 passed, 0 failed
```

## whole output: test_site_moments -- --only=smugglers_cove
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org
  [PASS] MO1 9 kinds with a stage []
  [PASS] MO2 smugglers_cove: staged in 5 of 6 levels, new faults of the walk [], no room in ["den 0 (chasm (414, 72, 414))"]
  [PASS] MO6 the water rises 0.48 m (30.8, 32.1, 38.6), the hull 0.32 m
  [FAIL] MO7 loaded while it rose: it stands at 38.8
SUMMARY test_site_moments: 3 passed, 1 failed
```

