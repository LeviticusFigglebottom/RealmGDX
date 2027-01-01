# RES 1231_204931_quests-r_gt7 (FINAL)
- **FINAL**, GT7, 2027-01-01 07:30 UTC. claude/prod-quests-interface-trial1-p4 3393d8d6f. **Taken by GT7, 20:57 UTC: test_orientation_card_moves_on, test_task_card_live, test_orientation_live, test_first_evening_hall.** What is not named here is not mine.
- Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME per run, up to 3 jobs beside; extensions built from the branch's own sources.
- **0 green, 4 red.** SCRIPT ERROR lines: 1. Orphan or leak lines: 0 suites.

**test_task_card_live does not load: line 106, `var beat := line.card_beat()`,** has no type to infer: `card_beat()` does not exist on ValleyOrientation in the joined tree (seen on quests-u, where the typed copy stops at that call).
**test_orientation_card_moves_on OM6 [0, 0, []]:** the test watches the road's card (`_choice`); in the joined tree `valley_orientation.gd` hands what is told to the journal's own card (`WorldHudOrchestrator.tell_task`), so there is nothing to see where it looks. A copy that reads `_task_card().current()["paragraph"]` too runs here ("reads the journal's card"); its row says whether the game tells all three.
**The copy that reads the journal's card saw the cards, one after the other** ("Marta has been watching the door ...", "Marta's nephew Wilkin ...", "Gorm Ironhand is dead ..."). OM6 still said red because the test sets four facts (heard, yes, gorm, tally), and expects only the last three: "heard" now has a card of its own. A second copy that waits for all four runs as "mended copy, all four told".

**Superseded by 1231_211827_quests-u** (0a3f38f2f) for test_task_card_live, test_orientation_live and test_first_evening_hall: ended or not begun here, no verdict. All four things are told by the journal's card, one after the other (the second copy); that copy's OM6 stays red by comparison of the words only, names being put into them on the way (_walked_names); I did not follow that further.

## Red
- `test_orientation_card_moves_on` rc 1, 197 s, 0 SCRIPT ERROR, peak 4864 MB, 1 beside at start
    - FAIL OM6 each is told once, one after the other, and goes by itself  [0, 0, []]
    - ORIENTATION MOVES ON: FAIL (5 checks, 1 failed)
- `test_task_card_live` rc 1, 2 s, 1 SCRIPT ERROR, peak 0 MB, 1 beside at start
    - SCRIPT ERROR: Parse Error: Cannot infer the type of "beat" variable because the value doesn't have a set type.
- `test_orientation_card_moves_on:mended copy, reads the journal's card` rc 1, 192 s, 0 SCRIPT ERROR, peak 4620 MB, 2 beside at start
    - FAIL OM6 each is told once, one after the other, and goes by itself  [3, 1171, ["Marta has been watching the door since I came. She has not said for whom.", "Marta\'s nephew Wilkin is two days late with a wagon of oil and salt. She fears that the men on the crag have him. Ser Aldric has seen their camp.", "Gorm Ironhand is dead. There is a wagon at the back of the camp."]]
    - ORIENTATION MOVES ON: FAIL (5 checks, 1 failed)
- `test_orientation_card_moves_on:mended copy, all four told` rc -9 (killed, memory?), 97 s, 0 SCRIPT ERROR, peak 4527 MB, 1 beside at start
    - no FAIL line; last lines:
    - Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org
- `test_orientation_card_moves_on:mended copy, all four told` rc 1, 139 s, 0 SCRIPT ERROR, peak 4711 MB, 1 beside at start
    - FAIL OM6 each is told once, one after the other, and goes by itself  [4, 3433, ["Marta has been watching the door since I came. She has not said for whom.", "Marta\'s nephew Wilkin is two days late with a wagon of oil and salt. She fears that the men on the crag have him. Ser Aldric has seen their camp.", "Gorm Ironhand is dead. There is a wagon at the back of the camp.", "Wilkin is not here. They sent him down Hollo
    - ORIENTATION MOVES ON: FAIL (5 checks, 1 failed)

## Green
| suite | commit | verdict | s | peak GB | orphan or leak lines |
|---|---|---|---|---|---|
none yet
