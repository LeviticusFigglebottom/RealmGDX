# Result 1230_151720_creatures_gt6 (complete, by GT6)
- branch: claude/prod-creatures-handtrial @ 8f5b0107; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **0 pass, 1 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

taken by GT6: suites test_hand_line, 15:18 UTC. **What is not named here is free.**

**Red as the trial means it:** the old rope under the new test (8f5b0107 says so), and the test sees it: HL1 twice, HL2 and HL5.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_hand_line | 8f5b0107 | **FAIL** rc=1 | 44 | 3.2 | 0 |

**test_hand_line** @ 8f5b0107 (rc=1, 44 s)
```
FAIL HL1 wound up: from the coil in the left hand through the right hand to the hook
FAIL HL1 it goes round over her head on every side (1 of 4 quarters, 0.73 m out of level)
FAIL HL2 thrown: the rope is out of the open right hand (0.00 m from it) and runs from the coil
FAIL HL5 the cutlass is in her hand only where her hand is free for it ["sits 0.00", "gets_up 0.30", "hangs 0.00", "pulled_up 0.50", "lets_go 0.50"]
HAND LINE: FAILED (3 passed, 4 failed)
```
