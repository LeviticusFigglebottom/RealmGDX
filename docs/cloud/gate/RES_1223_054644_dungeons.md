# Result 1223_054644_dungeons (part, 3 to come, by GT6)
- branch: claude/prod-moments @ 3565a8fc; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly unless said
- **0 pass, 1 red, 3 to come**; SCRIPT ERROR lines: 0; leaks at exit: none

| suite | verdict | s | SCRIPT ERROR |
|---|---|---|---|
| test_site_moments -- --plant=harsh --only=mine | **FAIL** rc=1 | 100 | 0 |

**test_site_moments -- --plant=harsh --only=mine** (rc=1, 100 s)
```
  [FAIL] MO3 nothing while he stands 0.9 m from the door (true); warned true; not on him in the way (fell: true); then it falls (true), passable false, written ["begun:0"]
  [FAIL] MO4 a second player from within: "[E] Make it safe", 0 pulls, open false, written ["begun:0"]
SUMMARY test_site_moments: 8 passed, 2 failed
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

