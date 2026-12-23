# Result 1223_054644_dungeons (final, by GT6)
- branch: claude/prod-moments @ 3565a8fc; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly unless said
- **0 pass, 4 red, 0 to come**; SCRIPT ERROR lines: 10; leaks at exit: none

It parses and runs. **First run: 12 passed, 3 failed, 5 SCRIPT ERRORs.**
- The SCRIPT ERROR, five times: `site_moments.gd:384` in `SiteMoments._berth`: Invalid access to property or key 'sand' on a base object of type 'Dictionary'. smugglers_cove is staged in 0 of 6 levels.
- barrow: 5 of 6 staged, and each staged one adds an UNREACHABLE_POINT set_piece.
- MO4 from within gets 0 pulls: red **without** a plant too, so it says nothing about --plant=harsh.
- Plants, against the first run: **forget** adds MO7 twice (caught). **walled --only=mine** adds "MO4 from the outside" and "MO4 loaded again" (caught). **harsh --only=mine** adds MO3 "not on him in the way (fell: true)" (caught).

| suite | verdict | s | SCRIPT ERROR |
|---|---|---|---|
| test_site_moments -- --plant=harsh --only=mine | **FAIL** rc=1 | 100 | 0 |
| test_site_moments | **FAIL** rc=1 | 288 | 5 |
| test_site_moments -- --plant=forget | **FAIL** rc=1 | 312 | 5 |
| test_site_moments -- --plant=walled --only=mine | **FAIL** rc=1 | 106 | 0 |

**test_site_moments -- --plant=harsh --only=mine** (rc=1, 100 s)
```
  [FAIL] MO3 nothing while he stands 0.9 m from the door (true); warned true; not on him in the way (fell: true); then it falls (true), passable false, written ["begun:0"]
  [FAIL] MO4 a second player from within: "[E] Make it safe", 0 pulls, open false, written ["begun:0"]
SUMMARY test_site_moments: 8 passed, 2 failed
```

**test_site_moments** (rc=1, 288 s)
```
  [FAIL] MO2 barrow: staged in 5 of 6 levels, new faults of the walk ["den 1: UNREACHABLE_POINT:set_piece:L0R01@(360, 40, 358)", "hold 0: UNREACHABLE_POINT:set_piece:L0R04@(824, 24, 360)", "hold 1: UNREACHABLE_POINT:set_piece:L0R01@(360, 40, 824)", "delve 0: UNREACHABLE_POINT:set_piece:L1R05@(268, 24, 140)", "delve 1: UNREACHABLE_POINT:set_piece:L0R01@(360, 40, 592)"], no room in ["den 0 (round (212, 66, 212))"]
SCRIPT ERROR: Invalid access to property or key 'sand' on a base object of type 'Dictionary'.
          at: SiteMoments._berth (res://world/dungeons/site/site_moments.gd:384)
SCRIPT ERROR: Invalid access to property or key 'sand' on a base object of type 'Dictionary'.
          at: SiteMoments._berth (res://world/dungeons/site/site_moments.gd:384)
SCRIPT ERROR: Invalid access to property or key 'sand' on a base object of type 'Dictionary'.
          at: SiteMoments._berth (res://world/dungeons/site/site_moments.gd:384)
SCRIPT ERROR: Invalid access to property or key 'sand' on a base object of type 'Dictionary'.
          at: SiteMoments._berth (res://world/dungeons/site/site_moments.gd:384)
SCRIPT ERROR: Invalid access to property or key 'sand' on a base object of type 'Dictionary'.
          at: SiteMoments._berth (res://world/dungeons/site/site_moments.gd:384)
  [FAIL] MO2 smugglers_cove: staged in 0 of 6 levels, new faults of the walk [], no room in ["den 0 (chasm (414, 72, 414))", "den 1 (rect (170, 54, 172))", "hold 0 (blob (168, 65, 170))", "hold 1 (rect (164, 57, 172))", "delve 0 (blob (170, 58, 166))", "delve 1 (rect (164, 57, 172))"]
  [FAIL] MO4 a second player from within: "[E] Make it safe", 0 pulls, open false, written ["begun:0"]
SUMMARY test_site_moments: 12 passed, 3 failed
```

**test_site_moments -- --plant=forget** (rc=1, 312 s)
```
  [FAIL] MO2 barrow: staged in 5 of 6 levels, new faults of the walk ["den 1: UNREACHABLE_POINT:set_piece:L0R01@(360, 40, 358)", "hold 0: UNREACHABLE_POINT:set_piece:L0R04@(824, 24, 360)", "hold 1: UNREACHABLE_POINT:set_piece:L0R01@(360, 40, 824)", "delve 0: UNREACHABLE_POINT:set_piece:L1R05@(268, 24, 140)", "delve 1: UNREACHABLE_POINT:set_piece:L0R01@(360, 40, 592)"], no room in ["den 0 (round (212, 66, 212))"]
SCRIPT ERROR: Invalid access to property or key 'sand' on a base object of type 'Dictionary'.
          at: SiteMoments._berth (res://world/dungeons/site/site_moments.gd:384)
SCRIPT ERROR: Invalid access to property or key 'sand' on a base object of type 'Dictionary'.
          at: SiteMoments._berth (res://world/dungeons/site/site_moments.gd:384)
SCRIPT ERROR: Invalid access to property or key 'sand' on a base object of type 'Dictionary'.
          at: SiteMoments._berth (res://world/dungeons/site/site_moments.gd:384)
SCRIPT ERROR: Invalid access to property or key 'sand' on a base object of type 'Dictionary'.
          at: SiteMoments._berth (res://world/dungeons/site/site_moments.gd:384)
SCRIPT ERROR: Invalid access to property or key 'sand' on a base object of type 'Dictionary'.
          at: SiteMoments._berth (res://world/dungeons/site/site_moments.gd:384)
  [FAIL] MO2 smugglers_cove: staged in 0 of 6 levels, new faults of the walk [], no room in ["den 0 (chasm (414, 72, 414))", "den 1 (rect (170, 54, 172))", "hold 0 (blob (168, 65, 170))", "hold 1 (rect (164, 57, 172))", "delve 0 (blob (170, 58, 166))", "delve 1 (rect (164, 57, 172))"]
  [FAIL] MO7 loaded after the fall: the heap lies in way -1 (false), it can be dug
  [FAIL] MO4 a second player from within: "", 0 pulls, open true, written []
  [FAIL] MO7 loaded in the middle of the fight: 0 of them are up
SUMMARY test_site_moments: 10 passed, 5 failed
```

**test_site_moments -- --plant=walled --only=mine** (rc=1, 106 s)
```
  [FAIL] MO4 from the outside: "[E] Pull the stones away", 9 pulls, open false, written ["begun:0"]
  [FAIL] MO4 a second player from within: "[E] Make it safe", 0 pulls, open false, written ["begun:0"]
  [FAIL] MO4 loaded again it is still open, and there is nothing to dig
SUMMARY test_site_moments: 7 passed, 3 failed
```

## whole output: test_site_moments -- --plant=harsh --only=mine
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org
  [PASS] MO1 3 kinds with a stage []
  [PASS] MO2 mine: staged in 6 of 6 levels, new faults of the walk [], no room in []
  [PASS] MO7 a save in which nothing has happened has no such row
  [FAIL] MO3 nothing while he stands 0.9 m from the door (true); warned true; not on him in the way (fell: true); then it falls (true), passable false, written ["begun:0"]
  [PASS] MO3 who stands still through all the stones loses 27 of 100 (100 before)
  [PASS] MO7 loaded after the fall: the heap lies in way 0 (true), it can be dug
  [PASS] MO4 from the outside: "[E] Pull the stones away", 4 pulls, open true, written ["begun:0", "dug"]
  [FAIL] MO4 a second player from within: "[E] Make it safe", 0 pulls, open false, written ["begun:0"]
  [PASS] MO4 loaded again it is still open, and there is nothing to dig
  [PASS] MO8 begun by the second player: it falls here too, and only once: ["begun:0"]
SUMMARY test_site_moments: 8 passed, 2 failed
```

## whole output: test_site_moments
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org
  [PASS] MO1 3 kinds with a stage []
  [PASS] MO2 mine: staged in 6 of 6 levels, new faults of the walk [], no room in []
  [FAIL] MO2 barrow: staged in 5 of 6 levels, new faults of the walk ["den 1: UNREACHABLE_POINT:set_piece:L0R01@(360, 40, 358)", "hold 0: UNREACHABLE_POINT:set_piece:L0R04@(824, 24, 360)", "hold 1: UNREACHABLE_POINT:set_piece:L0R01@(360, 40, 824)", "delve 0: UNREACHABLE_POINT:set_piece:L1R05@(268, 24, 140)", "delve 1: UNREACHABLE_POINT:set_piece:L0R01@(360, 40, 592)"], no room in ["den 0 (round (212, 66, 212))"]
SCRIPT ERROR: Invalid access to property or key 'sand' on a base object of type 'Dictionary'.
          at: SiteMoments._berth (res://world/dungeons/site/site_moments.gd:384)
          GDScript backtrace (most recent call first):
              [0] _berth (res://world/dungeons/site/site_moments.gd:384)
              [1] lay (res://world/dungeons/site/site_moments.gd:58)
              [2] _levels (res://world/dungeons/tests/test_site_moments.gd:116)
              [3] _run (res://world/dungeons/tests/test_site_moments.gd:64)
SCRIPT ERROR: Invalid access to property or key 'sand' on a base object of type 'Dictionary'.
          at: SiteMoments._berth (res://world/dungeons/site/site_moments.gd:384)
          GDScript backtrace (most recent call first):
              [0] _berth (res://world/dungeons/site/site_moments.gd:384)
              [1] lay (res://world/dungeons/site/site_moments.gd:58)
              [2] _levels (res://world/dungeons/tests/test_site_moments.gd:116)
              [3] _run (res://world/dungeons/tests/test_site_moments.gd:64)
SCRIPT ERROR: Invalid access to property or key 'sand' on a base object of type 'Dictionary'.
          at: SiteMoments._berth (res://world/dungeons/site/site_moments.gd:384)
          GDScript backtrace (most recent call first):
              [0] _berth (res://world/dungeons/site/site_moments.gd:384)
              [1] lay (res://world/dungeons/site/site_moments.gd:58)
              [2] _levels (res://world/dungeons/tests/test_site_moments.gd:116)
              [3] _run (res://world/dungeons/tests/test_site_moments.gd:64)
SCRIPT ERROR: Invalid access to property or key 'sand' on a base object of type 'Dictionary'.
          at: SiteMoments._berth (res://world/dungeons/site/site_moments.gd:384)
          GDScript backtrace (most recent call first):
              [0] _berth (res://world/dungeons/site/site_moments.gd:384)
              [1] lay (res://world/dungeons/site/site_moments.gd:58)
              [2] _levels (res://world/dungeons/tests/test_site_moments.gd:116)
              [3] _run (res://world/dungeons/tests/test_site_moments.gd:64)
SCRIPT ERROR: Invalid access to property or key 'sand' on a base object of type 'Dictionary'.
          at: SiteMoments._berth (res://world/dungeons/site/site_moments.gd:384)
          GDScript backtrace (most recent call first):
              [0] _berth (res://world/dungeons/site/site_moments.gd:384)
              [1] lay (res://world/dungeons/site/site_moments.gd:58)
              [2] _levels (res://world/dungeons/tests/test_site_moments.gd:116)
              [3] _run (res://world/dungeons/tests/test_site_moments.gd:64)
  [FAIL] MO2 smugglers_cove: staged in 0 of 6 levels, new faults of the walk [], no room in ["den 0 (chasm (414, 72, 414))", "den 1 (rect (170, 54, 172))", "hold 0 (blob (168, 65, 170))", "hold 1 (rect (164, 57, 172))", "delve 0 (blob (170, 58, 166))", "delve 1 (rect (164, 57, 172))"]
  [PASS] MO7 a save in which nothing has happened has no such row
  [PASS] MO3 nothing while he stands 0.9 m from the door (true); warned true; not on him in the way (fell: false); then it falls (true), passable false, written ["begun:0"]
  [PASS] MO3 who stands still through all the stones loses 27 of 100 (100 before)
  [PASS] MO7 loaded after the fall: the heap lies in way 0 (true), it can be dug
  [PASS] MO4 from the outside: "[E] Pull the stones away", 4 pulls, open true, written ["begun:0", "dug"]
  [FAIL] MO4 a second player from within: "[E] Make it safe", 0 pulls, open false, written ["begun:0"]
  [PASS] MO4 loaded again it is still open, and there is nothing to dig
  [PASS] MO8 begun by the second player: it falls here too, and only once: ["begun:0"]
  [PASS] MO5 3 of 3 lay still until he came; up one after another: [["site_0/L0R04/moment_crew#0", 3.4], ["site_0/L0R04/moment_crew#1", 4.9], ["site_0/L0R04/moment_crew#2", 6.4]]
  [PASS] MO7 loaded in the middle of the fight: 3 of them are up
  [PASS] MO5 all down: it is over (true), written true, and they are not there again after a load (0)
SUMMARY test_site_moments: 12 passed, 3 failed
```

## whole output: test_site_moments -- --plant=forget
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org
  [PASS] MO1 3 kinds with a stage []
  [PASS] MO2 mine: staged in 6 of 6 levels, new faults of the walk [], no room in []
  [FAIL] MO2 barrow: staged in 5 of 6 levels, new faults of the walk ["den 1: UNREACHABLE_POINT:set_piece:L0R01@(360, 40, 358)", "hold 0: UNREACHABLE_POINT:set_piece:L0R04@(824, 24, 360)", "hold 1: UNREACHABLE_POINT:set_piece:L0R01@(360, 40, 824)", "delve 0: UNREACHABLE_POINT:set_piece:L1R05@(268, 24, 140)", "delve 1: UNREACHABLE_POINT:set_piece:L0R01@(360, 40, 592)"], no room in ["den 0 (round (212, 66, 212))"]
SCRIPT ERROR: Invalid access to property or key 'sand' on a base object of type 'Dictionary'.
          at: SiteMoments._berth (res://world/dungeons/site/site_moments.gd:384)
          GDScript backtrace (most recent call first):
              [0] _berth (res://world/dungeons/site/site_moments.gd:384)
              [1] lay (res://world/dungeons/site/site_moments.gd:58)
              [2] _levels (res://world/dungeons/tests/test_site_moments.gd:116)
              [3] _run (res://world/dungeons/tests/test_site_moments.gd:64)
SCRIPT ERROR: Invalid access to property or key 'sand' on a base object of type 'Dictionary'.
          at: SiteMoments._berth (res://world/dungeons/site/site_moments.gd:384)
          GDScript backtrace (most recent call first):
              [0] _berth (res://world/dungeons/site/site_moments.gd:384)
              [1] lay (res://world/dungeons/site/site_moments.gd:58)
              [2] _levels (res://world/dungeons/tests/test_site_moments.gd:116)
              [3] _run (res://world/dungeons/tests/test_site_moments.gd:64)
SCRIPT ERROR: Invalid access to property or key 'sand' on a base object of type 'Dictionary'.
          at: SiteMoments._berth (res://world/dungeons/site/site_moments.gd:384)
          GDScript backtrace (most recent call first):
              [0] _berth (res://world/dungeons/site/site_moments.gd:384)
              [1] lay (res://world/dungeons/site/site_moments.gd:58)
              [2] _levels (res://world/dungeons/tests/test_site_moments.gd:116)
              [3] _run (res://world/dungeons/tests/test_site_moments.gd:64)
SCRIPT ERROR: Invalid access to property or key 'sand' on a base object of type 'Dictionary'.
          at: SiteMoments._berth (res://world/dungeons/site/site_moments.gd:384)
          GDScript backtrace (most recent call first):
              [0] _berth (res://world/dungeons/site/site_moments.gd:384)
              [1] lay (res://world/dungeons/site/site_moments.gd:58)
              [2] _levels (res://world/dungeons/tests/test_site_moments.gd:116)
              [3] _run (res://world/dungeons/tests/test_site_moments.gd:64)
SCRIPT ERROR: Invalid access to property or key 'sand' on a base object of type 'Dictionary'.
          at: SiteMoments._berth (res://world/dungeons/site/site_moments.gd:384)
          GDScript backtrace (most recent call first):
              [0] _berth (res://world/dungeons/site/site_moments.gd:384)
              [1] lay (res://world/dungeons/site/site_moments.gd:58)
              [2] _levels (res://world/dungeons/tests/test_site_moments.gd:116)
              [3] _run (res://world/dungeons/tests/test_site_moments.gd:64)
  [FAIL] MO2 smugglers_cove: staged in 0 of 6 levels, new faults of the walk [], no room in ["den 0 (chasm (414, 72, 414))", "den 1 (rect (170, 54, 172))", "hold 0 (blob (168, 65, 170))", "hold 1 (rect (164, 57, 172))", "delve 0 (blob (170, 58, 166))", "delve 1 (rect (164, 57, 172))"]
  [PASS] MO7 a save in which nothing has happened has no such row
  [PASS] MO3 nothing while he stands 0.9 m from the door (true); warned true; not on him in the way (fell: false); then it falls (true), passable false, written ["begun:0"]
  [PASS] MO3 who stands still through all the stones loses 27 of 100 (100 before)
  [FAIL] MO7 loaded after the fall: the heap lies in way -1 (false), it can be dug
  [PASS] MO4 from the outside: "[E] Pull the stones away", 4 pulls, open true, written ["begun:0", "dug"]
  [FAIL] MO4 a second player from within: "", 0 pulls, open true, written []
  [PASS] MO4 loaded again it is still open, and there is nothing to dig
  [PASS] MO8 begun by the second player: it falls here too, and only once: ["begun:0"]
  [PASS] MO5 3 of 3 lay still until he came; up one after another: [["site_0/L0R04/moment_crew#0", 3.4], ["site_0/L0R04/moment_crew#1", 4.9], ["site_0/L0R04/moment_crew#2", 6.4]]
  [FAIL] MO7 loaded in the middle of the fight: 0 of them are up
  [PASS] MO5 all down: it is over (true), written true, and they are not there again after a load (0)
SUMMARY test_site_moments: 10 passed, 5 failed
```

## whole output: test_site_moments -- --plant=walled --only=mine
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org
  [PASS] MO1 3 kinds with a stage []
  [PASS] MO2 mine: staged in 6 of 6 levels, new faults of the walk [], no room in []
  [PASS] MO7 a save in which nothing has happened has no such row
  [PASS] MO3 nothing while he stands 0.9 m from the door (true); warned true; not on him in the way (fell: false); then it falls (true), passable false, written ["begun:0"]
  [PASS] MO3 who stands still through all the stones loses 27 of 100 (100 before)
  [PASS] MO7 loaded after the fall: the heap lies in way 0 (true), it can be dug
  [FAIL] MO4 from the outside: "[E] Pull the stones away", 9 pulls, open false, written ["begun:0"]
  [FAIL] MO4 a second player from within: "[E] Make it safe", 0 pulls, open false, written ["begun:0"]
  [FAIL] MO4 loaded again it is still open, and there is nothing to dig
  [PASS] MO8 begun by the second player: it falls here too, and only once: ["begun:0"]
SUMMARY test_site_moments: 7 passed, 3 failed
```

