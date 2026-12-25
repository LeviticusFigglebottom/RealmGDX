# Result 1225_060304_people-walk_gt10 (part, 2 to come, by GT10)
- branch: claude/prod-people-walk @ 9e03991f; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **1 pass, 1 red, 2 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

**Taken by GT10, 06:04 UTC: test_every_script_loads, test_place_folk, test_place_folk_walk, test_land_dress.** What is not named here is free.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_every_script_loads | 9e03991f | pass | 124 | 3.0 | 0 |
| test_place_folk | 9e03991f | **FAIL** rc=1 | 102 | 3.1 | 0 |

**test_place_folk** @ 9e03991f (rc=1, 102 s)
```
FAIL PF8 toll_bridge 2: he is spoken to over his counter  [2.3 m; goal not reachable]
```
