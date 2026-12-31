# Result 1231_213242_slopes-dry6-p4_gt8 (FINAL, 21:51 UTC, by GT8)
- branch: claude/prod-slopes-probe3@a2a5425f; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | verdict | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|---|
| test_probe_dry6 | **FAIL** | 1 | 114 | 0 | 0 |

**test_probe_dry6** (rc=1, 114 s)
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org

PASS seed 6 frozen large: 31 places (2 a town or city), 40 sites, 156 roads, 461 houses, 0 of them in the water
PASS seed 6 frozen large: the great water makes no fault in the plan []
FAIL-LIST seed 6 frozen large: no way on from (1846.0, 2965.0): -8.1 m from the shore, ground -12.5, water -10.1; rays of 12 m, 45 degrees apart, shore and ground each second metre: [["-9/-12.6", "-8/-12.5", "-8/-12.4", "-8/-12.3", "-7/-12.2", "-7/-12.1"], ["-7/-12.3", "-6/-11.9", "-5/-11.5", "-3/-11.0", "-1/-10.6", "0/-9.8"], ["-7/-12.1", "-5/-11.7", "-4/-11.3", "-3/-11.0", "-1/-10.6", "-0/-10.3"], ["-7/-12.1", "-6/-11.9", "-6/-11.8", "-5/-11.9", "-6/-13.0", "-6/-13.7"], ["-8/-12.3", "-7/-12.2", "-6/-12.0", "-6/-11.8", "-5/-11.7", "-5/-11.7"], ["-8/-12.5", "-7/-12.2", "-6/-12.0", "-6/-11.8", "-5/-11.7", "-5/-11.6"], ["-9/-12.6", "-8/-12.3", "-7/-12.1", "-6/-11.8", "-5/-11.9", "-4/-12.2"], ["-9/-12.8", "-9/-12.6", "-8/-12.4", "-7/-12.2", "-7/-12.5", "-6/-13.3"]]
FAIL-LIST seed 6 frozen large: no way on from (1846.0, 2965.0): -8.1 m from the shore, ground -12.5, water -10.1; rays of 12 m, 45 degrees apart, shore and ground each second metre: [["-9/-12.6", "-8/-12.5", "-8/-12.4", "-8/-12.3", "-7/-12.2", "-7/-12.1"], ["-7/-12.3", "-6/-11.9", "-5/-11.5", "-3/-11.0", "-1/-10.6", "0/-9.8"], ["-7/-12.1", "-5/-11.7", "-4/-11.3", "-3/-11.0", "-1/-10.6", "-0/-10.3"], ["-7/-12.1", "-6/-11.9", "-6/-11.8", "-5/-11.9", "-6/-13.0", "-6/-13.7"], ["-8/-12.3", "-7/-12.2", "-6/-12.0", "-6/-11.8", "-5/-11.7", "-5/-11.7"], ["-8/-12.5", "-7/-12.2", "-6/-12.0", "-6/-11.8", "-5/-11.7", "-5/-11.6"], ["-9/-12.6", "-8/-12.3", "-7/-12.1", "-6/-11.8", "-5/-11.9", "-4/-12.2"], ["-9/-12.8", "-9/-12.6", "-8/-12.4", "-7/-12.2", "-7/-12.5", "-6/-13.3"]]
     landings laid 380, kept 380, ended sooner 1
FAIL seed 6 frozen large: from every landing's end one walks on [[(1854.0, 2974.0), 11.6263122558594], [(1838.0, 2956.0), 11.6263122558594]]
PASS seed 6 frozen large: 380 landings, none breaks off in a step []
     73 s
PASS planted: a town and a road in the water are both told
PASS 1 worlds laid, 2 towns and cities in them
GREAT WATER DRY 1 FAILED
```

**Taken by GT8, 21:42 UTC: test_probe_dry6.** What is not named here is free.

