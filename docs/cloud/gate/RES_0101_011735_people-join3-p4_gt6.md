# Result 0101_011735_people-join3-p4_gt6 (FINAL, complete, by GT6)
- branch: claude/prod-people-p4-join @ c12d109c; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **0 pass, 1 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

taken by GT6: suites test_first_evening_keys, test_evening_by_mouse, 01:20 UTC. **What is not named here is free.**

test_evening_by_mouse: superseded by 0101_012418_people-join4-p4, where GT6 has it.

test_first_evening_keys: 14 of 15, only FE2, the old arrival card (see 0101_004159_people-join2-p4_gt6). This commit is from before its cure 515a8104; join4 has it. FE3 is green here.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_first_evening_keys | c12d109c | **FAIL** rc=1 | 265 | 6.5 | 0 |

**test_first_evening_keys** @ c12d109c (rc=1, 265 s)
```
FAIL FE2 E opens Marta's talk, the number keys go through it, Esc ends it -- ["set down (2.2 m short)", ["scene:row:who", "scene:row:look", "scene:row:bed", "scene:row:go", "flagon:room", "topic:rumours", "menu:questions", "stories:ask", "people:72057594037927939", "topic:self", "topic:prices", "menu:back"], "", 2, true]
```
