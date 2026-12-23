# Result 1223_062433_dungeons (final, by GT6)
- branch: claude/prod-moments @ 6676012c; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly unless said
- **0 pass, 4 red, 0 to come**; SCRIPT ERROR lines: 0; leaks at exit: none

Every fault of 1223_054644 is mended, no SCRIPT ERROR. **One new red in the plain run: MO7 "loaded while it rose: it stands at 38.8".** Harsh is caught (MO3).
Walled is caught (MO4 three times).
Forget is caught (MO7 twice). "MO7 loaded while it rose" is red with the plant and without it, so that one is the only real red.

| suite | verdict | s | SCRIPT ERROR |
|---|---|---|---|
| test_site_moments -- --plant=harsh --only=mine | **FAIL** rc=1 | 100 | 0 |
| test_site_moments | **FAIL** rc=1 | 325 | 0 |
| test_site_moments -- --plant=walled --only=mine | **FAIL** rc=1 | 128 | 0 |
| test_site_moments -- --plant=forget | **FAIL** rc=1 | 377 | 0 |

**test_site_moments -- --plant=harsh --only=mine** (rc=1, 100 s)
```
  [FAIL] MO3 nothing while he stands 0.9 m from the door (true); warned true; not on him in the way (fell: true); then it falls (true), passable false, written ["begun:0"]
SUMMARY test_site_moments: 9 passed, 1 failed
```

**test_site_moments** (rc=1, 325 s)
```
  [FAIL] MO7 loaded while it rose: it stands at 38.8
SUMMARY test_site_moments: 16 passed, 1 failed
```

**test_site_moments -- --plant=walled --only=mine** (rc=1, 128 s)
```
  [FAIL] MO4 from the outside: "[E] Pull the stones away", 9 pulls, open false, written ["begun:0"]
  [FAIL] MO4 a second player from within: "[E] Pull the stones away", 9 pulls, open false, written ["begun:0"]
  [FAIL] MO4 loaded again it is still open, and there is nothing to dig
SUMMARY test_site_moments: 7 passed, 3 failed
```

**test_site_moments -- --plant=forget** (rc=1, 377 s)
```
  [FAIL] MO7 loaded after the fall: the heap lies in way -1 (false), it can be dug
  [FAIL] MO4 a second player from within: "", 0 pulls, open true, written []
  [FAIL] MO7 loaded in the middle of the fight: 0 of them are up
  [FAIL] MO7 loaded while it rose: it stands at 30.8
SUMMARY test_site_moments: 13 passed, 4 failed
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
  [PASS] MO4 a second player from within: "[E] Pull the stones away", 4 pulls, open true, written ["begun:0", "dug"]
  [PASS] MO4 loaded again it is still open, and there is nothing to dig
  [PASS] MO8 begun by the second player: it falls here too, and only once: ["begun:0"]
SUMMARY test_site_moments: 9 passed, 1 failed
```

## whole output: test_site_moments
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org
  [PASS] MO1 3 kinds with a stage []
  [PASS] MO2 mine: staged in 6 of 6 levels, new faults of the walk [], no room in []
  [PASS] MO2 barrow: staged in 6 of 6 levels, new faults of the walk [], no room in []
  [PASS] MO2 smugglers_cove: staged in 5 of 6 levels, new faults of the walk [], no room in ["den 0 (chasm (414, 72, 414))"]
  [PASS] MO7 a save in which nothing has happened has no such row
  [PASS] MO3 nothing while he stands 0.9 m from the door (true); warned true; not on him in the way (fell: false); then it falls (true), passable false, written ["begun:0"]
  [PASS] MO3 who stands still through all the stones loses 27 of 100 (100 before)
  [PASS] MO7 loaded after the fall: the heap lies in way 0 (true), it can be dug
  [PASS] MO4 from the outside: "[E] Pull the stones away", 4 pulls, open true, written ["begun:0", "dug"]
  [PASS] MO4 a second player from within: "[E] Pull the stones away", 4 pulls, open true, written ["begun:0", "dug"]
  [PASS] MO4 loaded again it is still open, and there is nothing to dig
  [PASS] MO8 begun by the second player: it falls here too, and only once: ["begun:0"]
  [PASS] MO5 3 of 3 lay still until he came; up one after another: [["site_0/L0R04/moment_crew#0", 3.4], ["site_0/L0R04/moment_crew#1", 4.9], ["site_0/L0R04/moment_crew#2", 6.4]]
  [PASS] MO7 loaded in the middle of the fight: 3 of them are up
  [PASS] MO5 all down: it is over (true), written true, and they are not there again after a load (0)
  [PASS] MO6 the water rises 0.48 m (30.8, 32.1, 38.6), the hull 0.32 m
  [FAIL] MO7 loaded while it rose: it stands at 38.8
SUMMARY test_site_moments: 16 passed, 1 failed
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
  [FAIL] MO4 a second player from within: "[E] Pull the stones away", 9 pulls, open false, written ["begun:0"]
  [FAIL] MO4 loaded again it is still open, and there is nothing to dig
  [PASS] MO8 begun by the second player: it falls here too, and only once: ["begun:0"]
SUMMARY test_site_moments: 7 passed, 3 failed
```

## whole output: test_site_moments -- --plant=forget
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org
  [PASS] MO1 3 kinds with a stage []
  [PASS] MO2 mine: staged in 6 of 6 levels, new faults of the walk [], no room in []
  [PASS] MO2 barrow: staged in 6 of 6 levels, new faults of the walk [], no room in []
  [PASS] MO2 smugglers_cove: staged in 5 of 6 levels, new faults of the walk [], no room in ["den 0 (chasm (414, 72, 414))"]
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
  [PASS] MO6 the water rises 0.48 m (30.8, 32.1, 38.6), the hull 0.32 m
  [FAIL] MO7 loaded while it rose: it stands at 30.8
SUMMARY test_site_moments: 13 passed, 4 failed
```

