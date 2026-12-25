# Result 1225_055343_people-elbows_gt10 (part, 4 to come, by GT10)
- branch: claude/prod-people-places @ 89209f1f; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **0 pass, 1 red, 4 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

**Taken by GT10, 05:58 UTC: test_elbows, test_place_folk, test_place_looks, test_said_gestures, test_court_day.** What is not named here is free.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_place_folk | 89209f1f | **FAIL** rc=1 | 123 | 3.2 | 0 |

**test_place_folk** @ 89209f1f (rc=1, 123 s)
```
FAIL PF8 toll_bridge 2: he is spoken to over his counter  [2.3 m; goal not reachable]
```
