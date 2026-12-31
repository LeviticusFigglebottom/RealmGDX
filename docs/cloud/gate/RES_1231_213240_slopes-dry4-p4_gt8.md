# Result 1231_213240_slopes-dry4-p4_gt8 (FINAL, 21:50 UTC, by GT8)
- branch: claude/prod-slopes-probe3@a2a5425f; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | verdict | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|---|
| test_probe_dry4 | **FAIL** | 1 | 107 | 0 | 0 |

**test_probe_dry4** (rc=1, 107 s)
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org

PASS seed 4 temperate medium: 23 places (2 a town or city), 38 sites, 130 roads, 378 houses, 0 of them in the water
PASS seed 4 temperate medium: the great water makes no fault in the plan []
FAIL-LIST seed 4 temperate medium: no way on from (2754.0, 3031.0): 2.4 m from the shore, ground -8.9, water -10.3; rays of 12 m, 45 degrees apart, shore and ground each second metre: [["2/-8.9", "3/-8.9", "2/-8.9", "2/-9.4", "1/-9.9", "-0/-10.5"], ["3/-8.8", "3/-8.6", "3/-8.4", "3/-8.8", "1/-9.9", "-1/-10.8"], ["3/-8.7", "3/-8.5", "2/-9.1", "0/-10.1", "-2/-11.2", "-3/-12.6"], ["3/-8.8", "3/-8.7", "3/-8.5", "2/-9.0", "1/-9.8", "-1/-10.8"], ["2/-8.9", "2/-8.9", "2/-9.0", "2/-9.4", "1/-9.8", "-0/-10.5"], ["2/-9.1", "2/-9.2", "2/-9.4", "1/-9.5", "1/-9.8", "-1/-10.7"], ["2/-9.1", "2/-9.3", "1/-9.5", "0/-10.0", "-1/-11.0", "-3/-12.3"], ["2/-9.0", "2/-9.2", "2/-9.3", "2/-9.4", "1/-9.9", "-1/-11.3"]]
FAIL-LIST seed 4 temperate medium: no way on from (2754.0, 3031.0): 2.4 m from the shore, ground -8.9, water -10.3; rays of 12 m, 45 degrees apart, shore and ground each second metre: [["2/-8.9", "3/-8.9", "2/-8.9", "2/-9.4", "1/-9.9", "-0/-10.5"], ["3/-8.8", "3/-8.6", "3/-8.4", "3/-8.8", "1/-9.9", "-1/-10.8"], ["3/-8.7", "3/-8.5", "2/-9.1", "0/-10.1", "-2/-11.2", "-3/-12.6"], ["3/-8.8", "3/-8.7", "3/-8.5", "2/-9.0", "1/-9.8", "-1/-10.8"], ["2/-8.9", "2/-8.9", "2/-9.0", "2/-9.4", "1/-9.8", "-0/-10.5"], ["2/-9.1", "2/-9.2", "2/-9.4", "1/-9.5", "1/-9.8", "-1/-10.7"], ["2/-9.1", "2/-9.3", "1/-9.5", "0/-10.0", "-1/-11.0", "-3/-12.3"], ["2/-9.0", "2/-9.2", "2/-9.3", "2/-9.4", "1/-9.9", "-1/-11.3"]]
     landings laid 97, kept 97, ended sooner 0
FAIL seed 4 temperate medium: from every landing's end one walks on [[(2770.0, 3034.0), 15.61669921875], [(2739.0, 3029.0), 15.61669921875]]
PASS seed 4 temperate medium: 97 landings, none breaks off in a step []
     65 s
PASS planted: a town and a road in the water are both told
PASS 1 worlds laid, 2 towns and cities in them
GREAT WATER DRY 1 FAILED
```

**Taken by GT8, 21:41 UTC: test_probe_dry4.** What is not named here is free.

