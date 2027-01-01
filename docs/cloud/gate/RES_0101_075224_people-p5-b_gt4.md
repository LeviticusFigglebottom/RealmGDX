# Result 0101_075224_people-p5-b_gt4 (part, 08:36 UTC, 1 to come)
- branch: claude/prod-people-p5; run on a5ad306e; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 31 Dec)
- 2 pass, 1 not green; SCRIPT ERROR 0

**test_hamlet_play on a5ad306e: HP3, HP4 and HP6 red, one cause, and by the code it is the player of the test, not the game.** MQ's village play meets PEOPLE's menu here for the first time. Whoever he asks has the page `["menu:questions", "farewell"]` (the log has it seven times); "hamlet:ask:..." is a question and stands behind "I have some questions" now. The play says it straight from the first page, gets "" and so never learns whom to ask: HP4 and HP6 follow. Cure in the plays' own hand (the library's `say`, so that every play has it): if the row is not on the page, press `menu:questions`, then `menu:more` up to four times, as test_fallen_ruler_told does. It was green on MQ's 81cc0420 and 1da52b0d without the menu (1310 and 1236 s).

The function is `say` in tests/hamlets/hamlet_play_lib.gd:161. The suite runs once more here with that cure in my copy.

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_followups | --fixed-fps 60 | PASS | 85 | 5.3 | 0 | - | a5ad306e |
| test_story_scene | - | PASS | 48 | 3.4 | 0 | - | a5ad306e |
| test_hamlet_play | - | RED (exit 1) | 790 | 5.7 | 0 | 2 | a5ad306e |

test_hamlet_play, the failing lines:
```
FAIL HP3 one who has no part in it says whom to ask; the journal has it, and its place  [ | ]
FAIL HP4 the goal led him to its people, outside, and into Uliamund  [{ "quarrier": 6, "hewer": 1, "trace": 1 } marks ["rich", "returned", "met_quarrier", "knew", "met_hewer", "found"]]
FAIL HP6 it ends by his word: ''; the village looks other than it did  [ | ["cart_body", "rubble", "rubble", "rubble"]]
SUMMARY 6/9
```

To come: test_hamlet_play (the questions pressed, in my copy of the library)
