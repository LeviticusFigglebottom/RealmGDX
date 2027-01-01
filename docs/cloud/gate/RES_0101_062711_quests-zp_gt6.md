# Result 0101_062711_quests-zp_gt6 (FINAL, complete, by GT6)
- branch: claude/prod-quests-p4 @ 44d2a6c8; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **3 pass, 1 red, 0 to come**; SCRIPT ERROR lines: 1; leak or orphan lines: 0

taken by GT6: suites test_first_evening_keys, test_first_evening_hall, test_orientation_live, test_wagon_and_boy, 06:29 UTC. **What is not named here is free.**

**test_first_evening_keys on 44d2a6c8: 13 of 15.**
- **FE7 "in again" is a slip of the test:** when Captain Reed stops him on the way, line 189 asks `p.read_card()`, which fun_qa_lib.gd does not have (SCRIPT ERROR); the way in breaks off there. It is `p.card_text()`. **The same line is in PEOPLE's 9c5667d7 and on the tip a66e47c0.** It only shows when the watch happens to stop him.
- FE3: one move of the lens in Marta's talk, in the old inn room: the now-and-then row (red 1 in 11 before). PEOPLE's cure for a slow frame (9a601a0697) is not in this branch.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_first_evening_keys | 44d2a6c8 | **FAIL** rc=1 | 267 | 6.8 | 1 |
| test_first_evening_hall | 44d2a6c8 | pass | 311 | 5.6 | 0 |
| test_orientation_live | 44d2a6c8 | pass | 281 | 5.3 | 0 |
| test_wagon_and_boy | 44d2a6c8 | pass | 163 | 5.2 | 0 |

**test_first_evening_keys** @ 44d2a6c8 (rc=1, 267 s)
```
FAIL FE3 one place for the lens in each conversation -- [1, 0, 0]
SCRIPT ERROR: Invalid call. Nonexistent function 'read_card' in base 'RefCounted (fun_qa_lib.gd)'.
FAIL FE7 in again: he does not sit at his place -- [false, false, false]
```
