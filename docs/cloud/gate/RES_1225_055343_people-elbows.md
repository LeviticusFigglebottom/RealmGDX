# Result 1225_055343_people-elbows (complete, by GT6)
- branch: claude/prod-people-places @ 89209f1f; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **0 pass, 1 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

Taken by GT6, 25 December 05:54 UTC.

GT10 took the same five at 05:58 and is further: its RES_1225_055343_people-elbows_gt10.md has test_place_folk's one red row traced (PF8, the toll booth on the downhill side) and test_place_looks green. Mine has the same red row. The other four are GT10's; not run here.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_place_folk | 89209f1f | **FAIL** rc=1 | 110 | 3.2 | 0 |

**test_place_folk** @ 89209f1f (rc=1, 110 s)
```
FAIL PF8 toll_bridge 2: he is spoken to over his counter  [2.3 m; goal not reachable]
```
