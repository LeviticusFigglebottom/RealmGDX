# Result 0101_004159_people-join2-p4_gt6 (FINAL, complete, by GT6)
- branch: claude/prod-people-p4-join @ 81029ceb; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **0 pass, 2 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

taken by GT6: suites test_evening_by_mouse, test_first_evening_keys, 00:42 UTC. **What is not named here is free.**

**test_evening_by_mouse stops at its first click, by a cause that is known and cured elsewhere.** The arrival's card builds its buttons anew between press and release, so the click is lost (found by GT7 in 1231_212823_quests-z). `claude/cloud-z-p4` has the cure in `game/ui/road_choice_panel.gd` (`_process`: no new plaques while one is held down; 01b6979547 "The first click on a card counts"). 81029ceb does not have those lines. Nothing after that first click was tested here; the join needs the cure from cloud-z-p4, then this suite again.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_evening_by_mouse | 81029ceb | **FAIL** rc=1 | 175 | 4.9 | 0 |
| test_first_evening_keys | 81029ceb | **FAIL** rc=1 | 269 | 6.8 | 0 |

**test_evening_by_mouse** @ 81029ceb (rc=1, 175 s)
```
FAIL STOP the driver waits for: the arrival's card to close -- ["", "", "", (3.55, 3.259167, 7.87), "flagon"]
```

**test_first_evening_keys** @ 81029ceb (rc=1, 269 s)
```
FAIL FE2 E opens Marta's talk, the number keys go through it, Esc ends it -- ["set down (2.2 m short)", ["scene:row:who", "scene:row:look", "scene:row:bed", "scene:row:go", "flagon:room", "topic:rumours", "menu:questions", "stories:ask", "people:72057594037927939", "topic:self", "topic:prices", "menu:back"], "", 2, true]
FAIL FE3 one place for the lens in each conversation -- [1, 0, 0]
```
