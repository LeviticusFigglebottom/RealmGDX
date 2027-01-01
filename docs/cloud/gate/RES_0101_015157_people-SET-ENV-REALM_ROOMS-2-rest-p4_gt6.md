# Result 0101_015157_people-SET-ENV-REALM_ROOMS-2-rest-p4_gt6 (FINAL, complete, by GT6)
- branch: claude/prod-people-p4-join @ 5dffb480; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **1 pass, 1 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

taken by GT6: suites test_sk_schools_live, test_first_evening_keys, 01:53 UTC. **What is not named here is free.**
**Each run here with REALM_ROOMS=2 set, as asked.**

**test_first_evening_keys stops at its first row (FE1), and that is the setting, not a fault of the game.** With REALM_ROOMS=2 the Flagon is a hall one walks into in the valley itself; this test presses E at the door and waits for the separate inn to load, which never comes (read in its `_enter`). The same evening in the hall is test_first_evening_hall and test_evening_by_mouse. To prove it, the same commit runs once more without the setting (row "without_REALM_ROOMS"). test_sk_schools_live is green with the setting.

The run without the setting is not needed any more: the suite is green on 73053e6a (0101_033359), where this test's journeys still begin in the old rooms (QA library, FD.rooms).

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_sk_schools_live | 5dffb480 | pass | 241 | 5.7 | 0 |
| test_first_evening_keys | 5dffb480 | **FAIL** rc=1 | 161 | 5.0 | 0 |

**test_first_evening_keys** @ 5dffb480 (rc=1, 161 s)
```
FAIL FE1 from New Journey to the taproom by W and E -- Find a bed for the night at the Sunken Flagon.
```
