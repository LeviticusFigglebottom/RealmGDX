# Result 0101_004159_people-join2-p4_gt6 (part, 1 to come, by GT6)
- branch: claude/prod-people-p4-join @ 81029ceb; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **0 pass, 1 red, 1 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

taken by GT6: suites test_evening_by_mouse, test_first_evening_keys, 00:42 UTC. **What is not named here is free.**

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_evening_by_mouse | 81029ceb | **FAIL** rc=1 | 175 | 4.9 | 0 |

**test_evening_by_mouse** @ 81029ceb (rc=1, 175 s)
```
FAIL STOP the driver waits for: the arrival's card to close -- ["", "", "", (3.55, 3.259167, 7.87), "flagon"]
```
