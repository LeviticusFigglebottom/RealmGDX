# Result 0101_012418_people-join4-p4_gt6 (FINAL, complete, by GT6)
- branch: claude/prod-people-p4-join @ e62a2598; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **1 pass, 1 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

taken by GT6: suites test_first_evening_keys, test_evening_by_mouse, 01:27 UTC. **What is not named here is free.**

**test_first_evening_keys: 14 of 15. The old arrival card is gone: FE2 is green for the first time on the join (515a8104 cured it), FE3 green too.**
The one red is FE7 "in again: he does not sit at his place" [false, false, false]: **he never got in, so the row says nothing of the dead man.** After F9 the captain of the watch (Torwald Reed, after the price of 211 on his head) stops him on the way to the door, his card opens, and the test's walk ends there ("interrupted: card:Captain Torwald Reed"). That is the game doing right and the test not answering him. Seen once before, on d5184c24; green on 81029ceb (twice) and c12d109c. Cure, for the test: answer or flee the watch, then go in.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_first_evening_keys | e62a2598 | **FAIL** rc=1 | 253 | 6.7 | 0 |
| test_evening_by_mouse | e62a2598 | pass | 337 | 5.6 | 0 |

**test_first_evening_keys** @ e62a2598 (rc=1, 253 s)
```
FAIL FE7 in again: he does not sit at his place -- [false, false, false]
```
