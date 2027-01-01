# Result 0101_004159_people-join2-p4_gt6 (FINAL, complete, by GT6)
- branch: claude/prod-people-p4-join @ 81029ceb; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **0 pass, 3 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

taken by GT6: suites test_evening_by_mouse, test_first_evening_keys, 00:42 UTC. **What is not named here is free.**

**test_evening_by_mouse stops at its first click, by a cause that is known and cured elsewhere.** The arrival's card builds its buttons anew between press and release, so the click is lost (found by GT7 in 1231_212823_quests-z). `claude/cloud-z-p4` has the cure in `game/ui/road_choice_panel.gd` (`_process`: no new plaques while one is held down; 01b6979547 "The first click on a card counts"). 81029ceb does not have those lines. Nothing after that first click was tested here; the join needs the cure from cloud-z-p4, then this suite again.

**test_first_evening_keys: 13 of 15, two red, both in Marta's talk.**
- FE2 "E opens Marta's talk, the number keys go through it, Esc ends it": the talk opened, her twelve rows were gone through and it closed. Of what the row asks that leaves only the last thing, that no card stands on the screen afterwards. The test does not print which card; a copy that prints it runs now.
- FE3 "one place for the lens": it moved once in her talk, by 5 cm, right after her first row (scene:row:who). The test allows 5 cm. Known as a row that is red now and then (1 of 11 on 4904c836).
  The cure "whoever you talk with stays" (53f8b8fe91) is in this commit, so this move of 5.4 cm is not her walking off; the likelier thing is that one of the two still settles in the first moment of the talk (not proved).

**Answer of the copy (second run, 14 of 15): FE2 is red again, FE3 is green [0, 0, 0].** So FE3 is the known now-and-then row, and **FE2 is steady and real: the opening's old card "A Warm Door Before the Holiday" ("Walk the room and listen to the tables") is still set when her talk ends**, while the line already says "Ask Ser Aldric about the crag."
- Cause, read in the sources and not tried: the overlay's first beat `arrival_hearth` used to be covered by the task's own card in the inn. ea5f3dfbf1 ("the first line, Wilkin's Wagon, in place of The Road In") took both calls out of `inn_evening.gd` (`OrientationInteriorCard.tick` and `marta_spoke`), and nothing puts the old beat away now.
- **ea5f3dfbf1 is in claude/cloud-z-p4 as well, so the build has the same card.** It is QUESTS' to say: put the beat away when he enters or when Marta's scene ends. If the card is wanted there, the row FE2 has to say so.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_evening_by_mouse | 81029ceb | **FAIL** rc=1 | 175 | 4.9 | 0 |
| test_first_evening_keys | 81029ceb | **FAIL** rc=1 | 269 | 6.8 | 0 |
| test_first_evening_keys_gt6copy | 81029ceb | **FAIL** rc=1 | 281 | 6.5 | 0 |

**test_evening_by_mouse** @ 81029ceb (rc=1, 175 s)
```
FAIL STOP the driver waits for: the arrival's card to close -- ["", "", "", (3.55, 3.259167, 7.87), "flagon"]
```

**test_first_evening_keys** @ 81029ceb (rc=1, 269 s)
```
FAIL FE2 E opens Marta's talk, the number keys go through it, Esc ends it -- ["set down (2.2 m short)", ["scene:row:who", "scene:row:look", "scene:row:bed", "scene:row:go", "flagon:room", "topic:rumours", "menu:questions", "stories:ask", "people:72057594037927939", "topic:self", "topic:prices", "menu:back"], "", 2, true]
FAIL FE3 one place for the lens in each conversation -- [1, 0, 0]
```

**test_first_evening_keys_gt6copy** @ 81029ceb (rc=1, 281 s)
```
FAIL FE2 E opens Marta's talk, the number keys go through it, Esc ends it -- ["set down (2.1 m short)", ["scene:row:who", "scene:row:look", "scene:row:bed", "scene:row:go", "flagon:room", "topic:rumours", "menu:questions", "stories:ask", "people:72057594037927939", "topic:self", "topic:prices", "menu:back"], "", 2, true]
```

test_first_evening_keys_gt6copy @ 81029ceb, lines asked for:
```
PROBE card after her talk: { "id": "arrival_hearth", "eyebrow": "First evening · arrival", "title": "A Warm Door Before the Holiday", "body": "Dusk settles over the yard, and the common room is already loud with dice, song, and hearth-smoke. Watch a moment — folk here tell you who they are before you ask.", "hint_template": "◆ Walk the room ({move}) and listen to the tables.", "actions": ["move", "look_around", "enter_inn", "hear_bark", "arrival_hearth"], "step_index": 0, "step_count": 5, "is_contextual": false, "hint_resolved": "◆ Walk the room (WASD) and listen to the tables." } her id 72057594037927937
FAIL FE2 E opens Marta's talk, the number keys go through it, Esc ends it -- ["set down (2.1 m short)", ["scene:row:who", "scene:row:look", "scene:row:bed", "scene:row:go", "flagon:room", "topic:rumours", "menu:questions", "stories:ask", "people:72057594037927939", "topic:self", "topic:prices", "menu:back"], "", 2, true]
PASS FE2 her own scene was gone through by its rows: he has heard of Wilkin and will go -- [{ "at_flagon": 1, "heard": 1, "spoke": 1, "yes": 1 }, "aldric"]
PASS FE3 E opens the talk of whom the prompt names, two more guests -- ["Odile", "Harl", "", ""]
PASS FE3 one place for the lens in each conversation -- [0, 0, 0]
```
