# Result 1231_212816_quests-x_gt9 (part, 2 to come, by GT9)
- branch: claude/prod-quests-interface-trial4-p4 @ a02e8c49; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **0 pass, 1 red, 2 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

**Taken by GT9, 21:29 UTC: test_evening_by_mouse, test_first_evening_hall, test_to_the_crag.** What is not named here is free.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_evening_by_mouse | a02e8c49 | **FAIL** rc=1 | 149 | 4.9 | 0 |

**test_evening_by_mouse** @ a02e8c49 (rc=1, 149 s)
```
FAIL STOP the driver waits for: the arrival's card to close -- ["", "", "", (3.55, 3.259167, 7.87), "flagon"]
```
